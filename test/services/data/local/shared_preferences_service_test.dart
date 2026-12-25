import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mysterium_vpn/services/data/storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

void main() {
  late Directory dir;
  late File file;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('prefs');
    // What a write cut short by a crash or a power loss leaves behind on Windows.
    file = File('${dir.path}/shared_preferences.json')..writeAsStringSync('\u0000' * 64);
    SharedPreferences.resetStatic();
    SharedPreferencesStorePlatform.instance = _JsonFileStore(file);
  });

  tearDown(() => dir.deleteSync(recursive: true));

  test('a prefs file that no longer parses is reset instead of stopping the start', () async {
    final service = SharedPreferenceService(storeFile: () async => file);

    await service.init();

    expect(file.existsSync(), isFalse);
    expect(service.readAll(), isEmpty);
  });

  test('so is one cut off inside a character, which does not even decode', () async {
    file.writeAsBytesSync([0x7B, 0x22, 0xC3]);
    final service = SharedPreferenceService(storeFile: () async => file);

    await service.init();

    expect(file.existsSync(), isFalse);
  });

  test('a prefs file that still parses is kept, and the failure passed on', () async {
    file.writeAsStringSync('{"flutter.onboarded":true}');
    SharedPreferencesStorePlatform.instance = _JsonFileStore(
      file,
      failure: const FileSystemException('The process cannot access the file'),
    );
    final service = SharedPreferenceService(storeFile: () async => file);

    await expectLater(service.init(), throwsA(isA<FileSystemException>()));
    expect(file.existsSync(), isTrue);
  });

  test('with no prefs file to reset, the failure is passed on', () async {
    final service = SharedPreferenceService(storeFile: () async => null);

    await expectLater(service.init(), throwsFormatException);
  });
}

/// Loads the way shared_preferences_windows does: decodes the whole file.
class _JsonFileStore extends InMemorySharedPreferencesStore {
  _JsonFileStore(this.file, {this.failure}) : super.empty();

  final File file;
  final Exception? failure;

  @override
  Future<Map<String, Object>> getAll() async {
    if (failure case final failure?) {
      throw failure;
    }
    if (file.existsSync()) {
      jsonDecode(file.readAsStringSync());
    }
    return super.getAll();
  }
}
