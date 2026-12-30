import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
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
    expect(await settings.splitTunnelMode(), SplitTunnelMode.exclude);
    for (final mode in SplitTunnelMode.values) {
      expect(await settings.splitTunnelApps(mode), isEmpty);
    }
    expect(settings.appliedSplit(), AppSplit.none);
  });

  test('keeps the picks of each mode and the applied split apart', () async {
    const applied = AppSplit(mode: SplitTunnelMode.include, apps: ['com.d']);
    await settings.setSplitTunnelEnabled(value: true);
    await settings.setSplitTunnelApps(SplitTunnelMode.exclude, {'com.a', 'com.b'});
    await settings.setSplitTunnelApps(SplitTunnelMode.include, {'com.c'});
    await settings.setAppliedSplit(applied);

    expect(await settings.splitTunnelEnabled(), isTrue);
    expect(await settings.splitTunnelApps(SplitTunnelMode.exclude), {'com.a', 'com.b'});
    expect(await settings.splitTunnelApps(SplitTunnelMode.include), {'com.c'});
    expect(settings.appliedSplit(), applied);

    await settings.setAppliedSplit(AppSplit.none);
    expect(settings.appliedSplit(), AppSplit.none);
  });

  test('the settings are read back from disk', () async {
    await settings.setSplitTunnelEnabled(value: true);
    await settings.setSplitTunnelMode(SplitTunnelMode.include);
    await settings.setSplitTunnelApps(SplitTunnelMode.exclude, {'com.a'});
    await settings.setSplitTunnelApps(SplitTunnelMode.include, {'com.b'});
    await Hive.box<UserData>('user_data').close();
    await Hive.openBox<UserData>('user_data');
    db = LocalDBService();
    await db.setUser(AuthUser(userId: 'u1', username: 'one'));
    settings = LocalConnectionSettingsRepository(db: db, prefs: await initTestPrefs());

    expect(await settings.splitTunnelEnabled(), isTrue);
    expect(await settings.splitTunnelMode(), SplitTunnelMode.include);
    expect(await settings.splitTunnelApps(SplitTunnelMode.exclude), {'com.a'});
    expect(await settings.splitTunnelApps(SplitTunnelMode.include), {'com.b'});
  });

  test('each account has its own picks', () async {
    await settings.setSplitTunnelEnabled(value: true);
    await settings.setSplitTunnelMode(SplitTunnelMode.include);
    await settings.setSplitTunnelApps(SplitTunnelMode.include, {'com.a'});

    await db.setUser(AuthUser(userId: 'u2', username: 'two'));
    expect(await settings.splitTunnelEnabled(), isFalse);
    expect(await settings.splitTunnelMode(), SplitTunnelMode.exclude);
    expect(await settings.splitTunnelApps(SplitTunnelMode.include), isEmpty);

    await db.setUser(AuthUser(userId: 'u1', username: 'one'));
    expect(await settings.splitTunnelApps(SplitTunnelMode.include), {'com.a'});
  });
}
