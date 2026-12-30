import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/repositories/repositories.dart';
import 'package:mysterium_vpn/services/data/local/adapters/adapters.dart';
import 'package:mysterium_vpn/services/data/storage.dart';

import '../support/test_prefs.dart';

void main() {
  late Directory hiveDir;
  late LocalDBService db;
  late LocalConnectionSettingsRepository settings;

  setUpAll(() async {
    hiveDir = await Directory.systemTemp.createTemp('connection_settings_repository_test_');
    Hive
      ..init(hiveDir.path)
      ..registerAdapter(UserDataAdapter())
      ..registerAdapter(ApprovalAdapter())
      ..registerAdapter(const BannerTypeAdapter(typeId: 4))
      ..registerAdapter(const ProtocolTypeAdapter(typeId: 7));
  });

  setUp(() async {
    await Hive.openBox<UserData>('user_data');
    db = LocalDBService();
    await db.setUser(AuthUser(userId: 'u1', username: 'one'));
    settings = LocalConnectionSettingsRepository(db: db, prefs: await initTestPrefs());
  });

  tearDown(() async {
    // setUser counts app opens in the background, and reads the box again after its first write.
    await Hive.box<UserData>('user_data').flush();
    await Hive.deleteBoxFromDisk('user_data');
  });

  tearDownAll(() async {
    await Hive.close();
    await hiveDir.delete(recursive: true);
  });

  test('split tunneling is off with nothing picked at first', () async {
    expect(await settings.splitTunnelEnabled(), isFalse);
    expect(await settings.excludedApps(), isEmpty);
    expect(settings.appliedExcludedApps(), isEmpty);
  });

  test('keeps the picks and the applied apps apart', () async {
    await settings.setSplitTunnelEnabled(value: true);
    await settings.setExcludedApps({'com.a', 'com.b'});
    await settings.setAppliedExcludedApps({'com.a'});

    expect(await settings.splitTunnelEnabled(), isTrue);
    expect(await settings.excludedApps(), {'com.a', 'com.b'});
    expect(settings.appliedExcludedApps(), {'com.a'});
  });

  test('the picks are read back from disk', () async {
    await settings.setSplitTunnelEnabled(value: true);
    await settings.setExcludedApps({'com.a'});
    await Hive.box<UserData>('user_data').close();
    await Hive.openBox<UserData>('user_data');
    db = LocalDBService();
    await db.setUser(AuthUser(userId: 'u1', username: 'one'));
    settings = LocalConnectionSettingsRepository(db: db, prefs: await initTestPrefs());

    expect(await settings.splitTunnelEnabled(), isTrue);
    expect(await settings.excludedApps(), {'com.a'});
  });

  test('each account has its own picks', () async {
    await settings.setSplitTunnelEnabled(value: true);
    await settings.setExcludedApps({'com.a'});

    await db.setUser(AuthUser(userId: 'u2', username: 'two'));
    expect(await settings.splitTunnelEnabled(), isFalse);
    expect(await settings.excludedApps(), isEmpty);

    await db.setUser(AuthUser(userId: 'u1', username: 'one'));
    expect(await settings.excludedApps(), {'com.a'});
  });
}
