import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:mobx/mobx.dart' hide when;
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/repositories/repositories.dart';
import 'package:mysterium_vpn/stores/stores.dart';

import '../support/mocks.dart';
import '../support/split_tunnel_db.dart';
import '../support/test_prefs.dart';

void main() {
  late MockLocalDBService db;
  late LocalConnectionSettingsRepository settings;
  late MockInstalledApps installedApps;
  late MockRemoteConfigStore remoteConfig;
  late MockVpnProtocolStore protocolStore;
  late MockAuthSessionStore authSessionStore;
  late MockAnalyticsStore analytics;
  late Observable<bool> signedIn;
  late Observable<ProtocolType> selectedProtocol;

  AppSplit exclude(List<String> apps) => AppSplit(mode: SplitTunnelMode.exclude, apps: apps);
  AppSplit include(List<String> apps) => AppSplit(mode: SplitTunnelMode.include, apps: apps);

  SplitTunnelStore create({SplitTunnelPlatform? platform = SplitTunnelPlatform.android}) {
    final store = SplitTunnelStore(
      settings: settings,
      installedApps: installedApps,
      remoteConfigStore: remoteConfig,
      protocolStore: protocolStore,
      authSessionStore: authSessionStore,
      analyticsStore: analytics,
      logger: MockTalker(),
      platform: platform,
    );
    addTearDown(store.disposeStore);
    return store;
  }

  /// The store as a fresh start of the app leaves it, with the settings read.
  Future<SplitTunnelStore> build({
    SplitTunnelPlatform? platform = SplitTunnelPlatform.android,
  }) async {
    final store = create(platform: platform);
    await pumpEventQueue();
    return store;
  }

  /// The device has [apps] only.
  void stubApps(List<InstalledApp> apps) {
    when(installedApps.list(picked: anyNamed('picked'))).thenAnswer((_) async => apps);
    when(installedApps.programs(any)).thenAnswer((call) async {
      final ids = call.positionalArguments.single as Iterable<String>;
      return {
        for (final app in apps)
          if (ids.contains(app.id)) app.id: app.programs,
      };
    });
  }

  void stubInstalled(Set<String> packages) =>
      stubApps([for (final package in packages) InstalledApp(id: package, name: package)]);

  setUp(() async {
    db = splitTunnelDb();
    settings = LocalConnectionSettingsRepository(db: db, prefs: await initTestPrefs());
    installedApps = MockInstalledApps();
    remoteConfig = MockRemoteConfigStore();
    protocolStore = MockVpnProtocolStore();
    authSessionStore = MockAuthSessionStore();
    analytics = MockAnalyticsStore();
    signedIn = Observable(true);
    when(authSessionStore.isAuthenticated).thenAnswer((_) => signedIn.value);
    when(remoteConfig.splitTunnelingEnabled).thenReturn(true);
    when(remoteConfig.splitTunnelingWindowsEnabled).thenReturn(true);
    selectedProtocol = Observable(ProtocolType.wireguard);
    when(protocolStore.protocol).thenAnswer((_) => selectedProtocol.value);
    stubInstalled({'com.a', 'com.b', 'com.c'});
  });

  group('availability', () {
    test('needs a system that can do it and the remote flag for it', () async {
      Future<bool> available(SplitTunnelPlatform? platform, {required bool android}) async {
        when(remoteConfig.splitTunnelingEnabled).thenReturn(android);
        when(remoteConfig.splitTunnelingWindowsEnabled).thenReturn(!android);
        return (await build(platform: platform)).isAvailable;
      }

      expect(await available(SplitTunnelPlatform.android, android: true), isTrue);
      expect(await available(SplitTunnelPlatform.android, android: false), isFalse);
      for (final platform in [SplitTunnelPlatform.windows, SplitTunnelPlatform.oldWindows]) {
        expect(await available(platform, android: false), isTrue);
        expect(await available(platform, android: true), isFalse);
      }
      for (final android in [true, false]) {
        expect(await available(null, android: android), isFalse);
      }
    });

    test('knows the protocols that can do it', () async {
      Future<Set<ProtocolType>> supported(SplitTunnelPlatform platform) async {
        final store = await build(platform: platform);
        return {
          for (final protocol in ProtocolType.values)
            if (runInAction(() {
              selectedProtocol.value = protocol;
              return store.isProtocolSupported;
            }))
              protocol,
        };
      }

      expect(await supported(SplitTunnelPlatform.android), {
        ProtocolType.wireguard,
        ProtocolType.vless,
      });
      expect(await supported(SplitTunnelPlatform.windows), {ProtocolType.wireguard});
      expect(await supported(SplitTunnelPlatform.oldWindows), isEmpty);
    });

    test('only Windows has a choice of what the picks do', () async {
      expect((await build()).hasModes, isFalse);
      expect((await build(platform: SplitTunnelPlatform.windows)).hasModes, isTrue);
      expect((await build(platform: SplitTunnelPlatform.oldWindows)).hasModes, isFalse);
    });
  });

  group('picks', () {
    test('toggling adds and removes an app, and survives a restart', () async {
      final store = await build();
      await store.toggleApp('com.a');
      await store.toggleApp('com.b');
      await store.toggleApp('com.a');

      expect(store.selected, {'com.b'});
      expect((await build()).selected, {'com.b'});
    });

    test('the switch survives a restart and keeps the picks', () async {
      final store = await build();
      await store.toggleApp('com.a');
      await store.setEnabled(value: true);
      expect((await build()).enabled, isTrue);

      await store.setEnabled(value: false);
      expect((await build()).enabled, isFalse);
      expect((await build()).selected, {'com.a'});
    });

    test('each mode has its own, and the mode survives a restart', () async {
      final store = await build(platform: SplitTunnelPlatform.windows);
      await store.toggleApp('com.a');
      await store.setMode(SplitTunnelMode.include);
      expect(store.selected, isEmpty);
      await store.toggleApp('com.b');

      final restarted = await build(platform: SplitTunnelPlatform.windows);
      expect(restarted.mode, SplitTunnelMode.include);
      expect(restarted.selected, {'com.b'});
      await restarted.setMode(SplitTunnelMode.exclude);
      expect(restarted.selected, {'com.a'});
    });

    test('analytics get the mode and a count, never the apps', () async {
      final store = await build(platform: SplitTunnelPlatform.windows);
      await store.toggleApp('com.a');
      await store.setEnabled(value: true);
      await store.setMode(SplitTunnelMode.include);
      await store.setMode(SplitTunnelMode.include);
      await store.setEnabled(value: false);

      verifyInOrder([
        analytics.logSplitTunnelToggled(enabled: true, mode: SplitTunnelMode.exclude, appCount: 1),
        analytics.logSplitTunnelModeChanged(SplitTunnelMode.include),
        analytics.logSplitTunnelToggled(enabled: false, mode: SplitTunnelMode.include, appCount: 0),
      ]);
      verifyNoMoreInteractions(analytics);
    });
  });

  group('accounts', () {
    test('signing out forgets the picks and signing in brings them back', () async {
      final store = await build(platform: SplitTunnelPlatform.windows);
      await store.setMode(SplitTunnelMode.include);
      await store.toggleApp('com.a');
      await store.setEnabled(value: true);

      runInAction(() => signedIn.value = false);
      expect(store.loaded, isFalse);
      expect(store.enabled, isFalse);
      expect(store.mode, SplitTunnelMode.exclude);
      expect(store.selected, isEmpty);
      expect(await store.split(ProtocolType.wireguard), AppSplit.none);

      runInAction(() => signedIn.value = true);
      expect(await store.split(ProtocolType.wireguard), include(['com.a']));
      expect(store.enabled, isTrue);
      expect(store.selected, {'com.a'});
    });

    // Nothing else asks for the store, so the first connect creates it, inside an action.
    test('the first connect after a start has the picks', () async {
      await settings.setSplitTunnelApps(SplitTunnelMode.exclude, {'com.a'});
      await settings.setSplitTunnelEnabled(value: true);

      expect(await runInAction(() => create().split(ProtocolType.wireguard)), exclude(['com.a']));
    });

    test('a connect right after the start waits for the picks', () async {
      await settings.setSplitTunnelApps(SplitTunnelMode.exclude, {'com.a'});
      final enabled = Completer<bool>();
      when(db.getSplitTunnelEnabled()).thenAnswer((_) => enabled.future);
      final store = await build();
      expect(store.loaded, isFalse);

      final split = store.split(ProtocolType.wireguard);
      await pumpEventQueue();
      verifyNever(installedApps.programs(any));

      enabled.complete(true);
      expect(await split, exclude(['com.a']));
      expect(store.loaded, isTrue);
    });

    test('settings that cannot be read leave split tunneling off', () async {
      when(db.getSplitTunnelApps(any)).thenAnswer((_) => Future.error(StateError('no')));
      await settings.setSplitTunnelEnabled(value: true);
      final store = await build();

      expect(store.enabled, isFalse);
      expect(await store.split(ProtocolType.wireguard), AppSplit.none);
      expect(store.loaded, isTrue, reason: 'the switch still works');
    });
  });

  group('split', () {
    Future<SplitTunnelStore> storeWithPicks({
      SplitTunnelPlatform? platform = SplitTunnelPlatform.android,
    }) async {
      final store = await build(platform: platform);
      await store.toggleApp('com.b');
      await store.toggleApp('com.a');
      await store.setEnabled(value: true);
      return store;
    }

    Future<AppSplit> splitOf(SplitTunnelStore store) => store.split(ProtocolType.wireguard);

    test('is sorted, so the same picks make the same tunnel', () async {
      expect(await splitOf(await storeWithPicks()), exclude(['com.a', 'com.b']));
    });

    test('is none while the switch is off', () async {
      final store = await storeWithPicks();
      await store.setEnabled(value: false);

      expect(await splitOf(store), AppSplit.none);
    });

    test('is none on other platforms', () async {
      for (final platform in [null, SplitTunnelPlatform.oldWindows]) {
        expect(await splitOf(await storeWithPicks(platform: platform)), AppSplit.none);
      }
    });

    test('is none with a protocol that cannot do it', () async {
      final store = await storeWithPicks();
      expect(await store.split(ProtocolType.vless), exclude(['com.a', 'com.b']));
      expect(await store.split(ProtocolType.openvpn), AppSplit.none);
    });

    test('is none once the remote flag is off, and the picks stay', () async {
      await storeWithPicks();
      when(remoteConfig.splitTunnelingEnabled).thenReturn(false);

      final store = await build();
      expect(await splitOf(store), AppSplit.none);
      expect(store.selected, {'com.a', 'com.b'});
    });

    test('is without an uninstalled app until it is back', () async {
      final store = await storeWithPicks();
      stubInstalled({'com.b'});
      expect(await splitOf(store), exclude(['com.b']));
      expect(store.selectedInstalled, {'com.b'});
      expect(store.selected, {'com.a', 'com.b'});

      stubInstalled({'com.a', 'com.b'});
      expect(await splitOf(store), exclude(['com.a', 'com.b']));
    });

    test('has the programs of each app as they are now, each once', () async {
      final store = await build(platform: SplitTunnelPlatform.windows);
      for (final id in ['Word', 'Mail']) {
        await store.toggleApp(id);
      }
      await store.setEnabled(value: true);
      stubApps(const [
        InstalledApp(id: 'Word', name: 'Word', programs: ['word.exe', 'sync.exe']),
        InstalledApp(id: 'Mail', name: 'Mail', programs: ['mail.exe', 'sync.exe']),
      ]);
      expect(await splitOf(store), exclude(['mail.exe', 'sync.exe', 'word.exe']));

      stubApps(const [
        InstalledApp(id: 'Word', name: 'Word', programs: [r'Office\*']),
      ]);
      expect(await splitOf(store), exclude([r'Office\*']));
    });

    test('has what the picked apps need when they alone use the VPN', () async {
      when(installedApps.companions).thenReturn(const ['vpn.exe']);
      final store = await storeWithPicks(platform: SplitTunnelPlatform.windows);
      expect(await splitOf(store), exclude(['com.a', 'com.b']));

      await store.setMode(SplitTunnelMode.include);
      expect(await splitOf(store), AppSplit.none, reason: 'nothing is picked');
      await store.toggleApp('com.c');
      expect(await splitOf(store), include(['com.c', 'vpn.exe']));

      stubInstalled({'com.a'});
      expect(await splitOf(store), AppSplit.none, reason: 'the picked app is gone');
    });

    group('while the picks are checked', () {
      /// What a connect goes with when [change] comes before the system's answer.
      Future<AppSplit> splitAfter(Future<void> Function(SplitTunnelStore) change) async {
        final store = await storeWithPicks(platform: SplitTunnelPlatform.windows);
        final answer = Completer<Map<String, List<String>>>();
        when(installedApps.programs(any)).thenAnswer((_) => answer.future);
        final split = splitOf(store);
        await pumpEventQueue();
        await change(store);
        answer.complete({
          'com.a': ['com.a'],
          'com.b': ['com.b'],
        });
        return split;
      }

      test('a new pick does not count unchecked', () async {
        expect(await splitAfter((it) => it.toggleApp('com.gone')), exclude(['com.a', 'com.b']));
      });

      test('an app taken back does not count', () async {
        expect(await splitAfter((it) => it.toggleApp('com.a')), exclude(['com.b']));
      });

      test('another mode has its own picks', () async {
        expect(await splitAfter((it) => it.setMode(SplitTunnelMode.include)), AppSplit.none);
      });

      test('switching off leaves none', () async {
        expect(await splitAfter((it) => it.setEnabled(value: false)), AppSplit.none);
      });

      test('signing out leaves none', () async {
        expect(
          await splitAfter((_) async => runInAction(() => signedIn.value = false)),
          AppSplit.none,
        );
      });
    });

    test('is none when the system cannot be asked, so everything stays in the VPN', () async {
      final store = await storeWithPicks();
      when(installedApps.programs(any)).thenThrow(PlatformException(code: 'x'));

      expect(await splitOf(store), AppSplit.none);
    });

    test('is none when the system does not answer, so a connect goes on', () async {
      final store = await storeWithPicks();
      when(installedApps.programs(any))
          .thenAnswer((_) => Completer<Map<String, List<String>>>().future);

      fakeAsync((async) {
        AppSplit? split;
        splitOf(store).then((it) => split = it).ignore();
        async.elapse(const Duration(seconds: 4));
        expect(split, isNull);
        async.elapse(const Duration(seconds: 1));
        expect(split, AppSplit.none);
      });
    });
  });

  group('the kill switch', () {
    test('is off on Windows for a tunnel that tells apps apart, in both modes', () async {
      final store = await build(platform: SplitTunnelPlatform.windows);
      await store.loadApps();
      await store.setEnabled(value: true);

      for (final mode in SplitTunnelMode.values) {
        await store.setMode(mode);
        await store.toggleApp('com.gone');
        expect(store.keepsKillSwitch(connected: false), isTrue, reason: 'all use the VPN');
        await store.toggleApp('com.a');
        expect(store.keepsKillSwitch(connected: false), isFalse, reason: '$mode');
      }
      await store.setEnabled(value: false);
      expect(store.keepsKillSwitch(connected: false), isTrue);
    });

    test('is back with the first tunnel for all apps', () async {
      final store = await build(platform: SplitTunnelPlatform.windows);
      await store.toggleApp('com.a');
      await store.setEnabled(value: true);
      store.onTunnelStart(await store.split(ProtocolType.wireguard));
      await store.setEnabled(value: false);

      expect(store.keepsKillSwitch(connected: true), isFalse);
      expect(store.keepsKillSwitch(connected: false), isTrue);
      store.onTunnelStart(await store.split(ProtocolType.wireguard));
      expect(store.keepsKillSwitch(connected: true), isTrue);
    });

    test('stays on Android for the apps that use the VPN', () async {
      final store = await build();
      await store.toggleApp('com.a');
      await store.setEnabled(value: true);
      store.onTunnelStart(await store.split(ProtocolType.wireguard));

      expect(store.keepsKillSwitch(connected: true), isTrue);
    });
  });

  group('needsReconnect', () {
    /// A store whose list of apps was opened, as it is before any pick.
    Future<SplitTunnelStore> open({
      SplitTunnelPlatform platform = SplitTunnelPlatform.android,
    }) async {
      final store = await build(platform: platform);
      await store.loadApps();
      return store;
    }

    Future<void> connect(SplitTunnelStore store) async =>
        store.onTunnelStart(await store.split(ProtocolType.wireguard));

    test('follows the picks against the running tunnel', () async {
      final store = await open();
      expect(store.needsReconnect, isFalse);

      await store.toggleApp('com.a');
      expect(store.needsReconnect, isFalse, reason: 'still off');

      await store.setEnabled(value: true);
      expect(store.needsReconnect, isTrue);

      await connect(store);
      expect(store.needsReconnect, isFalse);

      await store.toggleApp('com.b');
      expect(store.needsReconnect, isTrue);
      await store.toggleApp('com.b');
      expect(store.needsReconnect, isFalse, reason: 'back to what runs');

      await store.setEnabled(value: false);
      expect(store.needsReconnect, isTrue);
    });

    test('follows the mode', () async {
      final store = await open(platform: SplitTunnelPlatform.windows);
      await store.setEnabled(value: true);
      await store.setMode(SplitTunnelMode.include);
      expect(store.needsReconnect, isFalse, reason: 'nothing is picked, all use the VPN');

      await store.toggleApp('com.a');
      expect(store.needsReconnect, isTrue);
      await connect(store);
      expect(store.needsReconnect, isFalse);

      await store.setMode(SplitTunnelMode.exclude);
      expect(store.needsReconnect, isTrue);
      await store.toggleApp('com.a');
      expect(store.needsReconnect, isTrue, reason: 'the same app, the other way round');
    });

    test('the remote flag going off asks for one while the tunnel has a split', () async {
      final store = await open();
      await store.setEnabled(value: true);
      await store.toggleApp('com.a');
      await connect(store);

      when(remoteConfig.splitTunnelingEnabled).thenReturn(false);
      final restarted = await build();
      expect(restarted.isOn, isFalse);
      expect(restarted.needsReconnect, isTrue);

      await connect(restarted);
      expect(restarted.needsReconnect, isFalse);
    });

    test('an uninstalled pick alone does not ask for one', () async {
      final store = await build();
      await store.setEnabled(value: true);
      await store.toggleApp('com.gone');
      await store.loadApps();

      expect(store.needsReconnect, isFalse);
    });

    // Uninstalled, or without its launcher icon and still running: Android does not tell which.
    test('an app the tunnel tells apart that can no longer be picked asks for one', () async {
      final store = await open();
      await store.setEnabled(value: true);
      await store.toggleApp('com.a');
      await store.toggleApp('com.b');
      await connect(store);

      stubInstalled({'com.b'});
      await store.loadApps();
      expect(store.needsReconnect, isTrue);
      expect((await build()).needsReconnect, isTrue, reason: 'also after a restart');

      await connect(store);
      expect(store.needsReconnect, isFalse);
    });

    test('an app uninstalled before the connect does not ask for one after a restart', () async {
      stubInstalled({'com.b'});
      final store = await open();
      await store.setEnabled(value: true);
      await store.toggleApp('com.a');
      await store.toggleApp('com.b');
      await connect(store);

      expect((await build()).needsReconnect, isFalse);
    });

    test('knows after a restart what the tunnel went with', () async {
      final store = await open(platform: SplitTunnelPlatform.windows);
      await store.setMode(SplitTunnelMode.include);
      await store.setEnabled(value: true);
      await store.toggleApp('com.a');
      store.onTunnelStart(include(['com.a']));

      expect((await build(platform: SplitTunnelPlatform.windows)).needsReconnect, isFalse);
      store.onTunnelStart(exclude(['com.a']));
      expect((await build(platform: SplitTunnelPlatform.windows)).needsReconnect, isTrue);
    });

    test('does not ask before the picks are checked after a restart', () async {
      final store = await open();
      await store.setEnabled(value: true);
      await store.toggleApp('com.a');
      final answer = Completer<Map<String, List<String>>>();
      when(installedApps.programs(any)).thenAnswer((_) => answer.future);

      final restarted = await build();
      expect(restarted.needsReconnect, isFalse);
      answer.complete({
        'com.a': ['com.a'],
      });
      await pumpEventQueue();
      expect(restarted.needsReconnect, isTrue);
    });

    test('a connect without the picks asks for one, as they could not be checked', () async {
      await (await open()).toggleApp('com.a');
      when(installedApps.programs(any)).thenAnswer((_) => Future.error(StateError('no')));
      final store = await build();
      await store.setEnabled(value: true);
      expect(store.needsReconnect, isFalse);

      await connect(store);
      expect(store.needsReconnect, isTrue);

      stubInstalled({'com.a'});
      await connect(store);
      expect(store.needsReconnect, isFalse);
    });

    test('a failed check does not count for the next account', () async {
      await (await open()).toggleApp('com.a');
      when(installedApps.programs(any)).thenAnswer((_) => Future.error(StateError('no')));
      final store = await build();
      await store.setEnabled(value: true);
      await connect(store);

      runInAction(() => signedIn.value = false);
      runInAction(() => signedIn.value = true);
      await pumpEventQueue();
      expect(store.enabled, isTrue);
      expect(store.needsReconnect, isFalse);
    });

    test('an app picked after a connect counts, though only the picks were checked', () async {
      final store = await open();
      await store.setEnabled(value: true);
      await store.toggleApp('com.a');
      await connect(store);

      await store.toggleApp('com.b');
      expect(store.selectedInstalled, {'com.a', 'com.b'});
      expect(store.needsReconnect, isTrue);
    });
  });

  group('loadApps', () {
    const apps = [
      InstalledApp(id: 'com.c', name: 'zebra'),
      InstalledApp(id: 'com.b', name: 'Banana'),
      InstalledApp(id: 'com.a', name: 'apple'),
    ];

    List<String> names(SplitTunnelStore store) => [for (final app in store.apps!) app.name];

    setUp(() => stubApps(apps));

    test('puts the picked apps first, then goes by name', () async {
      final store = await build();
      await store.toggleApp('com.c');

      await store.loadApps();
      expect(names(store), ['zebra', 'apple', 'Banana']);
    });

    test('keeps the rows in place while apps are toggled', () async {
      final store = await build();
      await store.loadApps();
      await store.toggleApp('com.c');

      expect(names(store), ['apple', 'Banana', 'zebra']);
    });

    test('another mode brings its own picks to the top', () async {
      final store = await build(platform: SplitTunnelPlatform.windows);
      await store.toggleApp('com.c');
      await store.loadApps();

      await store.setMode(SplitTunnelMode.include);
      expect(names(store), ['apple', 'Banana', 'zebra']);
      await store.setMode(SplitTunnelMode.exclude);
      expect(names(store), ['zebra', 'apple', 'Banana']);
    });

    group('of what is only there as it was picked', () {
      const tool = InstalledApp(
        id: 'file:tool.exe',
        name: 'tool.exe',
        file: 'tool.exe',
        isOnlyPicked: true,
        insteadOf: {'tool.exe'},
      );
      late SplitTunnelStore store;

      setUp(() async {
        stubApps(const [...apps, tool]);
        store = await build(platform: SplitTunnelPlatform.windows);
        await store.toggleApp(tool.id);
      });

      test('shows it with the picks of its mode, until it is taken back', () async {
        await store.loadApps();
        expect(names(store), ['tool.exe', 'apple', 'Banana', 'zebra']);

        await store.setMode(SplitTunnelMode.include);
        expect(names(store), ['apple', 'Banana', 'zebra']);

        await store.setMode(SplitTunnelMode.exclude);
        await store.toggleApp(tool.id);
        expect(names(store), ['apple', 'Banana', 'zebra']);
      });

      test('shows it instead of the app of the same program, which then takes its place', () async {
        stubApps(const [...apps, tool, InstalledApp(id: 'tool.exe', name: 'Tool')]);
        await store.loadApps();
        expect(names(store), ['tool.exe', 'apple', 'Banana', 'zebra']);

        await store.toggleApp(tool.id);
        expect(names(store), ['Tool', 'apple', 'Banana', 'zebra']);
        await store.setMode(SplitTunnelMode.include);
        expect(names(store), ['apple', 'Banana', 'Tool', 'zebra']);
      });
    });

    test('asks for the picks of every mode, or a program picked by hand is not there', () async {
      final store = await build(platform: SplitTunnelPlatform.windows);
      await store.toggleApp('com.a');
      await store.setMode(SplitTunnelMode.include);
      await store.toggleApp('com.b');
      await store.loadApps();

      verify(installedApps.list(picked: {'com.a', 'com.b'})).called(1);
    });

    test('a failure is left for the view, and a retry clears it', () async {
      when(installedApps.list(picked: anyNamed('picked')))
          .thenAnswer((_) => Future.error(StateError('no')));
      final store = await build();
      await store.loadApps();
      expect(store.appsFuture!.status, FutureStatus.rejected);

      stubApps(apps);
      await store.loadApps();
      expect(store.appsFuture!.status, FutureStatus.fulfilled);
    });
  });

  group('addApp', () {
    const tool = InstalledApp(
      id: r'D:\tool.exe',
      name: 'Tool',
      programs: [r'D:\tool.exe'],
      file: 'tool.exe',
      isOnlyPicked: true,
    );

    late SplitTunnelStore store;

    void stubDialog(Future<InstalledApp?> Function() answer) =>
        when(installedApps.pickProgram(picked: anyNamed('picked'))).thenAnswer((_) => answer());

    List<String> ids() => [for (final app in store.apps!) app.id];

    setUp(() async {
      store = await build(platform: SplitTunnelPlatform.windows);
      await store.loadApps();
      await store.setEnabled(value: true);
    });

    test('puts the program on top of the list and picks it', () async {
      stubDialog(() async => tool);

      expect(await store.addApp(), isTrue);
      expect(ids(), [tool.id, 'com.a', 'com.b', 'com.c']);
      expect(store.selected, {tool.id});
      expect(store.selectedInstalled, {tool.id});
      expect(store.needsReconnect, isTrue);
    });

    test('does not take back an app that is picked already', () async {
      await store.toggleApp('com.b');
      stubDialog(() async => const InstalledApp(id: 'com.b', name: 'com.b'));

      expect(await store.addApp(), isTrue);
      expect(ids(), ['com.b', 'com.a', 'com.c']);
      expect(store.selected, {'com.b'});
      verify(installedApps.pickProgram(picked: {'com.b'})).called(1);
    });

    for (final (what, file, picked) in [
      ('nothing for an app that an older pick stands for', null, {'old'}),
      ('an app that only a file of was picked', 'b.exe', {'old', 'com.b'}),
    ]) {
      test('adds $what', () async {
        stubApps([
          for (final id in ['com.a', 'com.b']) InstalledApp(id: id, name: id),
          InstalledApp(
            id: 'old',
            name: 'com.b',
            file: file,
            isOnlyPicked: true,
            insteadOf: const {'com.b'},
          ),
        ]);
        await store.toggleApp('old');
        await store.loadApps();
        stubDialog(() async => const InstalledApp(id: 'com.b', name: 'com.b'));

        expect(await store.addApp(), isTrue);
        expect(store.selected, picked);
        expect(ids().toSet(), {...picked, 'com.a'});
      });
    }

    test('changes nothing when the user picks none', () async {
      stubDialog(() async => null);

      expect(await store.addApp(), isNull);
      expect(ids(), ['com.a', 'com.b', 'com.c']);
      expect(store.selected, isEmpty);
    });

    test('tells when the program cannot be picked, or the dialog failed', () async {
      for (final error in [const UnsuitableProgram(), StateError('no')]) {
        stubDialog(() => Future.error(error));
        expect(await store.addApp(), isFalse);
      }
      expect(store.selected, isEmpty);
    });

    test('leaves the next account alone after a sign-out meanwhile', () async {
      final answer = Completer<InstalledApp?>();
      stubDialog(() => answer.future);
      final added = store.addApp();
      runInAction(() => signedIn.value = false);
      answer.complete(tool);

      expect(await added, isNull);
      expect(store.selected, isEmpty);
    });
  });

  group('icon', () {
    const app = InstalledApp(id: 'com.a', name: 'A');

    test('is read once', () async {
      final bytes = Uint8List.fromList([1]);
      when(installedApps.icon(any, size: anyNamed('size'))).thenAnswer((_) async => bytes);
      final store = await build();

      expect(await store.icon(app), bytes);
      expect(await store.icon(app), bytes);
      verify(installedApps.icon(app, size: anyNamed('size'))).called(1);
    });

    test('a failure leaves the row without one', () async {
      when(installedApps.icon(any, size: anyNamed('size')))
          .thenAnswer((_) => Future.error(PlatformException(code: 'x')));

      expect(await (await build()).icon(app), isNull);
    });
  });
}
