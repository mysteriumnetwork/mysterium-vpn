import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:installed_apps/src/pixels.dart';
import 'package:installed_apps/src/windows_apps.dart';
import 'package:win32/win32.dart';

const _appsFolder = 'shell:AppsFolder';

/// The largest one that about every icon comes in.
const _commonIconSize = 48;

/// The longest path that Windows has.
const _longPath = 32768;

final _appUserModel = GUID('{9F4C2855-9F79-4B39-A8D0-E1D42DE1D5F3}');
final _link = GUID('{B9B4B3FC-2B51-4A42-B5D8-324146AFCF25}');
final _linkArguments = GUID('{436F2667-14E2-4FEB-B30A-146C53B5B674}');
final _version = GUID('{0CEF7D53-FA64-11D1-A203-0000F81FEDEE}');
final _enumItems = GUID('{94F60519-2850-4924-AA5A-D15E84868039}');

/// Everything in the list of all apps of the Start menu.
List<StartMenuEntry> startMenu() => _withCom((arena) {
  final folder = SHCreateItemFromParsingName<IShellItem>(
    PCWSTR(_appsFolder.toNativeUtf16(allocator: arena)),
    null,
  );
  final items = folder.bindToHandler<IEnumShellItems>(null, _enumItems.toNative(allocator: arena));
  folder.release();

  final entries = <StartMenuEntry>[];
  final next = arena<VTablePointer>();
  final fetched = arena<Uint32>();
  while (true) {
    items.next(1, next, fetched);
    if (fetched.value == 0) {
      break;
    }
    final item = IShellItem(next.value);
    final properties = IShellItem2.from(item);
    String? property(GUID set, int id) => _property(properties, set, id, arena);
    entries.add(
      StartMenuEntry(
        name: _displayName(item, SIGDN_NORMALDISPLAY),
        shellName: '$_appsFolder\\${_displayName(item, SIGDN_PARENTRELATIVEPARSING)}',
        target: property(_link, 2),
        arguments: property(_linkArguments, 100),
        packageFolder: property(_appUserModel, 15),
      ),
    );
    properties.release();
    item.release();
  }
  items.release();
  return entries;
});

/// What the program at [path] calls itself.
String? describeProgram(String path) => _withCom((arena) {
  final item = _item<IShellItem2>(path, arena);
  try {
    return _property(item, _version, 3, arena) ?? _property(item, _version, 7, arena);
  } finally {
    item.release();
  }
});

/// The icon of an app or a file as an image file, up to [size] pixels wide.
Uint8List shellIcon(String shellName, int size) => _withCom((arena) {
  final images = _item<IShellItemImageFactory>(shellName, arena);
  try {
    final icon = _image(images, size, arena);
    return (icon.isFramed ? _image(images, _commonIconSize, arena) : icon).toBitmapFile();
  } finally {
    images.release();
  }
});

/// Where this user keeps files of all kinds.
List<String> userFolders() => [
  for (final id in [FOLDERID_Desktop, FOLDERID_Documents, FOLDERID_Downloads]) ?_knownFolder(id),
];

String? _knownFolder(GUID id) => using((arena) {
  try {
    return _take(SHGetKnownFolderPath(id.toNative(allocator: arena), KF_FLAG_DEFAULT, null));
  } on WindowsException {
    return null;
  }
});

/// What the drive with this [letter] stands for, null if there is none.
String? driveTarget(String letter) => using((arena) {
  final target = arena<Uint16>(_longPath).cast<Utf16>();
  final drive = PCWSTR('$letter:'.toNativeUtf16(allocator: arena));
  final length = QueryDosDevice(drive, PWSTR(target), _longPath).value;
  return length == 0 ? null : target.toDartString();
});

/// The window that the user is working with.
int activeWindow() => GetForegroundWindow().address;

/// The program that the user picks from a dialog above [window], null for none.
String? pickProgramFile(int window) => _withCom((arena) {
  final dialog = createInstance<IFileOpenDialog>(FileOpenDialog);
  try {
    final types = arena<COMDLG_FILTERSPEC>();
    types.ref
      ..pszName = PWSTR('*.exe'.toNativeUtf16(allocator: arena))
      ..pszSpec = PWSTR('*.exe;*.lnk'.toNativeUtf16(allocator: arena));
    dialog
      ..setFileTypes(1, types)
      ..setOptions(FILEOPENDIALOGOPTIONS(dialog.getOptions() | FOS_FORCEFILESYSTEM));
    if (Platform.environment['ProgramFiles'] case final programs?) {
      final start = _item<IShellItem>(programs, arena);
      dialog.setDefaultFolder(start);
      start.release();
    }
    try {
      dialog.show(HWND(Pointer.fromAddress(window)));
    } on WindowsException catch (e) {
      if (e.hr == HRESULT_FROM_WIN32(ERROR_CANCELLED)) {
        return null;
      }
      rethrow;
    }
    final item = dialog.getResult()!;
    final path = _displayName(item, SIGDN_FILESYSPATH);
    item.release();
    return path;
  } finally {
    dialog.release();
  }
});

T _withCom<T>(T Function(Arena arena) body) {
  final started = CoInitializeEx(COINIT_APARTMENTTHREADED | COINIT_DISABLE_OLE1DDE);
  try {
    return using(body);
  } finally {
    if (!started.isError) {
      CoUninitialize();
    }
  }
}

T _item<T extends IUnknown>(String shellName, Arena arena) =>
    SHCreateItemFromParsingName<T>(PCWSTR(shellName.toNativeUtf16(allocator: arena)), null);

String _displayName(IShellItem item, SIGDN kind) => _take(item.getDisplayName(kind));

String? _property(IShellItem2 item, GUID set, int id, Arena arena) {
  final key = arena<PROPERTYKEY>();
  key.ref
    ..fmtid = set
    ..pid = id;
  try {
    final value = _take(item.getString(key));
    return value.isEmpty ? null : value;
  } on WindowsException {
    return null; // it has none
  }
}

String _take(PWSTR text) {
  final value = text.toDartString();
  CoTaskMemFree(text);
  return value;
}

Pixels _image(IShellItemImageFactory images, int size, Arena arena) {
  final wanted = arena<SIZE>().ref
    ..cx = size
    ..cy = size;
  final bitmap = images.getImage(wanted, SIIGBF_ICONONLY);
  try {
    return _pixels(bitmap, arena);
  } finally {
    DeleteObject(HGDIOBJ(bitmap));
  }
}

Pixels _pixels(HBITMAP bitmap, Arena arena) {
  final properties = arena<BITMAP>();
  if (GetObject(HGDIOBJ(bitmap), sizeOf<BITMAP>(), properties) == 0) {
    throw StateError('The icon is no bitmap');
  }
  final width = properties.ref.bmWidth;
  final height = properties.ref.bmHeight.abs();
  final format = arena<BITMAPINFO>();
  format.ref.bmiHeader
    ..biSize = sizeOf<BITMAPINFOHEADER>()
    ..biWidth = width
    ..biHeight = height
    ..biPlanes = 1
    ..biBitCount = 32
    ..biCompression = BI_RGB;
  final pixels = arena<Uint8>(width * height * 4);
  final screen = GetDC(null);
  final rows = GetDIBits(screen, bitmap, 0, height, pixels, format, DIB_RGB_COLORS);
  ReleaseDC(null, screen);
  if (rows == 0) {
    throw StateError('The icon has no pixels');
  }
  return Pixels(width, height, Uint8List.fromList(pixels.asTypedList(width * height * 4)));
}
