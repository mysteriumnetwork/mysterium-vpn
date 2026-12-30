import 'package:installed_apps/src/installed_app.dart';

/// An entry of the Start menu.
class StartMenuEntry {
  const StartMenuEntry({
    required this.name,
    required this.shellName,
    this.target,
    this.arguments,
    this.packageFolder,
  });

  final String name;

  /// What the shell finds it by.
  final String shellName;

  /// What a shortcut starts: the path of a program, or something else such as a link.
  final String? target;
  final String? arguments;

  /// Where an app that is a package, such as those of the Store, is installed.
  final String? packageFolder;
}

/// Folders of this machine and user, without a `\` at the end.
class WindowsFolders {
  const WindowsFolders({
    required this.windows,
    required this.containers,
    required this.localData,
    required this.shared,
  });

  final String windows;

  /// Those where every app has a folder of its own, such as `C:\Program Files`.
  final List<String> containers;

  /// `AppData\Local`.
  final String localData;

  /// Those that hold what has nothing to do with each other, such as Downloads.
  final List<String> shared;
}

/// What the rules have to know about files.
abstract interface class Disk {
  bool isFile(String path);
  bool isFolder(String path);

  /// Paths of the files and folders right in [folder], none if it cannot be read.
  ({List<String> files, List<String> folders}) list(String folder);

  String? read(String path);

  /// What the program at [path] calls itself.
  String? describe(String path);
}

// Folders within the one of an app. The first are named after a version and change with it.
final _versionFolder = RegExp(
  r'^((app-|v)?\d+(\.\d+)+|(version-)?[0-9a-f]{16,}|\*)$',
  caseSensitive: false,
);
final _innerFolder = RegExp(
  '^(bin(32|64)?|binaries|win(32|64)|x(64|86)|a(rm|md)64|(32|64)bit|current|'
  r'boot|cmd|launcher|runtime|tools|riot client)$',
  caseSensitive: false,
);

/// What people call a folder with programs of all kinds.
final _collection = RegExp(
  '^(portable ?(apps)?|(my ?)?(apps|games|programs|tools)|program files.*|soft(ware)?|'
  r'util(itie)?s|bin)$',
  caseSensitive: false,
);

final _steamGame = RegExp(r'^(.+\\steamapps\\common\\[^\\]+)\\', caseSensitive: false);
final _steamLibrary = RegExp(r'"path"\s+"([^"]+)"');

final _uninstaller = RegExp(r'^unins|uninstall|^(setup|installer)\.exe$', caseSensitive: false);

/// A file with an icon, which shortcuts made by the Windows Installer can have for a program.
final _placeholder = RegExp(r'\\Installer\\\{[0-9A-F-]{36}\}\\', caseSensitive: false);

/// Run what their arguments say, which is not theirs.
const _runtimes = {'java.exe', 'javaw.exe', 'python.exe', 'pythonw.exe', 'node.exe', 'pwsh.exe'};

/// Tells which programs belong to an app, as a tunnel knows no apps.
///
/// An app is everything in its folder except what belongs to another one of the Start menu. So
/// its helpers and updates are covered, and picking Word does not take Outlook along. A program
/// that was picked by hand is that one file, whatever else is in its folder.
class WindowsApps {
  WindowsApps(
    Iterable<StartMenuEntry> entries, {
    required this.folders,
    required this.disk,
    required this.ownProgram,
    Iterable<String> picked = const [],
  }) : _picked = {for (final id in picked) _key(id): id} {
    for (final entry in entries) {
      final app = _fromStartMenu(entry);
      if (app != null) {
        final other = _apps[_key(app.id)];
        if (other == null || app.isPlainerThan(other)) {
          _apps[_key(app.id)] = app;
        }
      }
    }
    for (final MapEntry(:key, value: id) in _picked.entries) {
      if (_isProgram(id) && !_apps.containsKey(key)) {
        if (_withoutEntry(id) case final app?) {
          _apps[key] = app;
        }
      }
    }
  }

  /// In front of the ID of a program that was picked by hand.
  static const _byHandMark = 'file:';

  final WindowsFolders folders;
  final Disk disk;

  /// This app, which is never one to pick.
  final String ownProgram;

  final Map<String, String> _picked;
  final _apps = <String, _App>{};

  /// The apps of the Start menu and the programs that were picked by hand. What was picked keeps
  /// the ID it was picked with.
  List<InstalledApp> list() => [
    ..._apps.values.map(_describe),
    for (final id in _picked.values)
      if (id.startsWith(_byHandMark)) ?_byHand(id),
  ];

  /// The app that the program at [path] belongs to, or the program as an app of its own. Null if
  /// it is none to pick: this app, or the one that Windows runs its services with.
  InstalledApp? pick(String path) {
    if (!_isProgram(path) ||
        _same(path, ownProgram) ||
        _nameOf(path).toLowerCase() == 'svchost.exe' ||
        _placeholder.hasMatch(path) ||
        !disk.isFile(path)) {
      return null;
    }
    final package = _packageOf(path);
    if (package != null) {
      final app = _find((app) => _same(app.id, package));
      return app == null ? null : _describe(app);
    }
    final home = _homeOf(path, listed: false);
    final app =
        _find((app) => app.program != null && _same(app.program!, path)) ??
        (home == null ? null : _find((app) => app.home != null && _same(app.home!, home)));
    return app == null ? _byHand(_asPicked('$_byHandMark${_idOf(path, home)}')) : _describe(app);
  }

  _App? _find(bool Function(_App app) test) => switch (_apps.values.where(test).toList()) {
    [final app] => app,
    _ => null,
  };

  InstalledApp _describe(_App app) => InstalledApp(
    id: _asPicked(app.id),
    name: app.name,
    programs: _programs(app),
    shellName: app.shellName,
  );

  /// Windows takes paths that differ in capital letters only for the same.
  String _asPicked(String id) => _picked[_key(id)] ?? id;

  _App? _fromStartMenu(StartMenuEntry entry) {
    final package = entry.packageFolder;
    if (package != null) {
      if (_isBelow(folders.windows, package) || _isBelow(package, ownProgram)) {
        return null;
      }
      final family = _nameOf(entry.shellName).split('!').first;
      // Some are only registered as a package and live in a folder like any other program.
      final home = _isInStoreFolder(package) ? null : package;
      final hasProgram = home == null
          // Web apps have none, they run in the browser.
          ? disk.read('$package\\AppxManifest.xml')?.contains('Executable="') ?? false
          : disk.list(home).files.any(_isProgram);
      return hasProgram ? _App(id: family, entry: entry, home: home) : null;
    }

    final program = entry.target?.replaceAll('"', '');
    if (program == null || !_isProgram(program)) {
      return null;
    }
    final file = _nameOf(program).toLowerCase();
    if ((_isBelow(folders.windows, program) && file != 'mstsc.exe') ||
        _same(program, ownProgram) ||
        _uninstaller.hasMatch(file) ||
        _placeholder.hasMatch(program) ||
        entry.name.toLowerCase().contains('uninstall') ||
        // Start a browser that is in the list itself.
        file.endsWith('_proxy.exe') ||
        file == 'private_browsing.exe' ||
        (_runtimes.contains(file) && entry.arguments != null) ||
        !disk.isFile(program)) {
      return null;
    }
    final home = _homeOf(program, listed: true);
    return _App(id: _idOf(program, home), entry: entry, program: program, home: home);
  }

  /// The app that was picked with [id] from the list and has no entry with that program any more.
  _App? _withoutEntry(String id) {
    final home = _homeOf(id, listed: true);
    // Squirrel starts its app with this, until an update lets the entry start the app itself.
    if (home != null && _same(id, '$home\\Update.exe') && disk.isFolder('$home\\packages')) {
      final now = _find((app) => app.program != null && app.home != null && _same(app.home!, home));
      if (now != null && !_picked.containsKey(_key(now.id))) {
        _apps.remove(_key(now.id));
        return _App(id: id, entry: now.entry, program: now.program, home: home);
      }
    }
    final program = _files(id).lastOrNull;
    return program == null
        ? null
        : _App(
            id: id,
            entry: StartMenuEntry(name: _titleOf(program), shellName: program),
            program: program,
            home: home,
          );
  }

  String _titleOf(String program) => disk.describe(program) ?? _nameOf(program);

  InstalledApp? _byHand(String id) {
    final programs = _files(id.substring(_byHandMark.length));
    if (programs.isEmpty) {
      return null;
    }
    return InstalledApp(
      id: id,
      name: _titleOf(programs.last),
      programs: programs,
      shellName: programs.last,
      file: _nameOf(programs.last),
    );
  }

  /// What [id] stands for now: a file, or one of each version that is there.
  List<String> _files(String id) {
    final star = id.indexOf(r'\*\');
    if (star < 0) {
      return [if (disk.isFile(id)) id];
    }
    return [
      for (final folder in disk.list(id.substring(0, star)).folders)
        if (_versionFolder.hasMatch(_nameOf(folder))) ..._files(folder + id.substring(star + 2)),
    ];
  }

  List<String> _programs(_App app) {
    if (app.home case final home?) {
      final others = _apps.values.where((it) => it != app);
      return [
        for (final folder in [home, ..._steamLibraries(home)]) ..._within(folder, others),
      ];
    }
    if (app.program case final program?) {
      return [program];
    }
    final package = app.entry.packageFolder!;
    return [
      // Of whatever version, as an update can come any time.
      '${package.substring(0, package.indexOf('_', _folderOf(package).length) + 1)}*',
      // What it has downloaded itself, such as a game.
      '${folders.localData}\\Packages\\${app.id}\\*',
    ];
  }

  /// Where Steam, if this is its [home], has games on other drives.
  Iterable<String> _steamLibraries(String home) => _steamLibrary
      .allMatches(disk.read('$home\\steamapps\\libraryfolders.vdf') ?? '')
      .map((match) => '${match[1]}\\steamapps\\common'.replaceAll(RegExp(r'\\+'), r'\'))
      .where((folder) => !_isBelow(home, folder) && disk.isFolder(folder));

  /// All there is in [folder] but [others], as few entries as possible.
  List<String> _within(String folder, Iterable<_App> others) {
    final inside = [
      for (final app in others)
        if (app.program != null && _isBelow(folder, app.program!)) app,
    ];
    if (inside.isEmpty) {
      return ['$folder\\*'];
    }
    final (:files, folders: subfolders) = disk.list(folder);
    return [
      for (final file in _programsAmong(files))
        if (!inside.any((app) => _same(app.program!, file))) file,
      for (final subfolder in subfolders)
        if (!inside.any((app) => app.home != null && _same(app.home!, subfolder)))
          ..._within(subfolder, inside),
    ];
  }

  /// The folder that is [program]'s alone, null if there is none.
  String? _homeOf(String program, {required bool listed}) {
    final game = _steamGame.firstMatch(program)?[1];
    if (game != null) {
      return game;
    }
    var home = _folderOf(program);
    var hasVersions = false;
    for (var parent = _folderOf(home); !_isShared(parent); parent = _folderOf(home)) {
      final isVersion = _versionFolder.hasMatch(_nameOf(home));
      if (!isVersion && !_innerFolder.hasMatch(_nameOf(home))) {
        // The Unreal Engine keeps a game in a folder beside its own.
        if (!disk.isFolder('$home\\Engine') && disk.isFolder('$parent\\Engine')) {
          return parent;
        }
        break;
      }
      hasVersions |= isVersion;
      home = parent;
    }
    if (_isShared(home)) {
      return null;
    }
    // Elsewhere a folder can hold programs of all kinds, which someone who picks one does not
    // expect to come along.
    final isItsOwn =
        listed ||
        hasVersions ||
        _isInContainer(home) ||
        _isNamedAfter(program, home) ||
        disk.isFolder('$home\\Engine');
    return isItsOwn ? home : null;
  }

  bool _isShared(String folder) =>
      !folder.contains(r'\') ||
      _isBelow(folders.windows, '$folder\\') ||
      folders.shared.any((it) => _same(it, folder)) ||
      (_collection.hasMatch(_nameOf(folder)) &&
          _isShared(_folderOf(folder)) &&
          !_isInContainer(folder));

  bool _isInContainer(String folder) => folders.containers.any((it) => _isBelow(it, folder));

  /// Stays the same when a new version comes in a new folder.
  String _idOf(String program, String? home) => home == null
      ? program
      : [
          home,
          for (final part in program.substring(home.length + 1).split(r'\'))
            if (_versionFolder.hasMatch(part)) '*' else part,
        ].join(r'\');

  /// The app from the Store that [path] is in.
  String? _packageOf(String path) {
    for (var folder = _folderOf(path); folder.contains(r'\'); folder = _folderOf(folder)) {
      if (_isInStoreFolder(folder)) {
        return _familyOf(_nameOf(folder));
      }
    }
    return null;
  }
}

class _App {
  _App({required this.id, required this.entry, this.program, this.home});

  final String id;
  final StartMenuEntry entry;
  final String? program;
  final String? home;

  String get name => entry.name;
  String get shellName => entry.shellName;

  /// Several shortcuts can start the same program: the one without extras names it best.
  bool isPlainerThan(_App other) {
    final difference = (entry.arguments ?? '').length - (other.entry.arguments ?? '').length;
    return difference < 0 || (difference == 0 && name.length < other.name.length);
  }
}

/// Whether [folder] has the name of the [program] in it, as `Telegram Desktop\Telegram.exe` does.
bool _isNamedAfter(String program, String folder) {
  String plain(String name) => name.toLowerCase().replaceAll(_punctuation, '');
  final file = _nameOf(program);
  final name = plain(file.substring(0, file.length - '.exe'.length));
  return name.length > 2 && plain(_nameOf(folder)).startsWith(name);
}

final _punctuation = RegExp(r'[^\p{L}\p{N}]', unicode: true);

/// Whether the drive with this [target], such as `\Device\HarddiskVolume3`, is there for every
/// user, unlike one that is mapped, `\Device\LanmanRedirector\;Z:…`, or from SUBST, `\??\C:\…`.
bool isDriveForAll(String target) => !target.startsWith(r'\??\') && !target.contains(r'\;');

/// Whether [folder] is one of those that the Store gives to each version of an app.
bool _isInStoreFolder(String folder) =>
    _nameOf(_folderOf(folder)).toLowerCase() == 'windowsapps' && _nameOf(folder).contains('_');

/// A package is called `Name_Version_Architecture_Resource_Publisher`, its family `Name_Publisher`.
String _familyOf(String package) =>
    '${package.substring(0, package.indexOf('_'))}${package.substring(package.lastIndexOf('_'))}';

/// LibreOffice for one runs in the `soffice.bin` that its `soffice.exe` starts.
Iterable<String> _programsAmong(List<String> files) {
  final programs = {...files.where(_isProgram).map(_key)};
  return files.where((file) => programs.contains(_key(file).replaceFirst(_bin, '.exe')));
}

final _bin = RegExp(r'\.bin$');

String _key(String id) => id.toLowerCase();
bool _same(String a, String b) => a.toLowerCase() == b.toLowerCase();
bool _isBelow(String folder, String path) =>
    path.toLowerCase().startsWith('${folder.toLowerCase()}\\');
bool _isProgram(String path) => path.toLowerCase().endsWith('.exe') && path.startsWith(_drive);
final _drive = RegExp(r'[A-Za-z]:\\');

String _folderOf(String path) {
  final end = path.lastIndexOf(r'\');
  return end < 0 ? '' : path.substring(0, end);
}

String _nameOf(String path) => path.substring(path.lastIndexOf(r'\') + 1);
