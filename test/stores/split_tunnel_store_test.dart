import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:mobx/mobx.dart' hide when;
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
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

  SplitTunnelStore create({bool isAndroid = true}) {
    final store = SplitTunnelStore(
      settings: settings,
      installedApps: installedApps,
      remoteConfigStore: remoteConfig,
      protocolStore: protocolStore,
      authSessionStore: authSessionStore,
      analyticsStore: analytics,
      logger: MockTalker(),
      isAndroid: isAndroid,
    );
    addTearDown(store.disposeStore);
    return store;
  }

  /// The store as a fresh start of the app leaves it, with the settings read.
  Future<SplitTunnelStore> build({bool isAndroid = true}) async {
    final store = create(isAndroid: isAndroid);
    await pumpEventQueue();
    return store;
  }

  /// Android answers with the packages of [installed] only.
  void stubInstalled(Set<String> installed) => when(installedApps.installed(any)).thenAnswer(
    (call) async =>
        (call.positionalArguments.single as List<String>).where(installed.contains).toList(),
  );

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
    when(protocolStore.protocol).thenReturn(ProtocolType.wireguard);
    stubInstalled({'com.a', 'com.b', 'com.c'});
  });

  group('availability', () {
    test('needs Android and the remote flag', () async {
      expect((await build()).isAvailable, isTrue);
      expect((await build(isAndroid: false)).isAvailable, isFalse);

      when(remoteConfig.splitTunnelingEnabled).thenReturn(false);
      expect((await build()).isAvailable, isFalse);
    });

    // The text shown for an unsupported protocol names OpenVPN.
    test('supports every protocol but OpenVPN', () async {
      for (final protocol in ProtocolType.values) {
        when(protocolStore.protocol).thenReturn(protocol);
        expect(
          (await build()).isProtocolSupported,
          protocol != ProtocolType.openvpn,
          reason: '$protocol',
        );
      }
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

    test('analytics get a count, never the apps', () async {
      final store = await build();
      await store.toggleApp('com.a');
      await store.setEnabled(value: true);

      verify(analytics.logSplitTunnelToggled(enabled: true, appCount: 1)).called(1);
    });
  });

  group('accounts', () {
    test('signing out forgets the picks and signing in brings them back', () async {
      final store = await build();
      await store.toggleApp('com.a');
      await store.setEnabled(value: true);

      runInAction(() => signedIn.value = false);
      expect(store.loaded, isFalse);
      expect(store.enabled, isFalse);
      expect(store.selected, isEmpty);
      expect(await store.excludedApps(), isEmpty);

      runInAction(() => signedIn.value = true);
      expect(await store.excludedApps(), ['com.a']);
      expect(store.enabled, isTrue);
      expect(store.selected, {'com.a'});
    });

    // Nothing else asks for the store, so the first connect creates it, inside an action.
    test('the first connect after a start has the picks', () async {
      await settings.setExcludedApps({'com.a'});
      await settings.setSplitTunnelEnabled(value: true);

      expect(await runInAction(() => create().excludedApps()), ['com.a']);
    });

    test('a connect right after the start waits for the picks', () async {
      await settings.setExcludedApps({'com.a'});
      final enabled = Completer<bool>();
      when(db.getSplitTunnelEnabled()).thenAnswer((_) => enabled.future);
      final store = await build();
      expect(store.loaded, isFalse);

      final excluded = store.excludedApps();
      await pumpEventQueue();
      verifyNever(installedApps.installed(any));

      enabled.complete(true);
      expect(await excluded, ['com.a']);
      expect(store.loaded, isTrue);
    });

    test('settings that cannot be read leave split tunneling off', () async {
      when(db.getSplitTunnelApps()).thenAnswer((_) => Future.error(StateError('no')));
      await settings.setSplitTunnelEnabled(value: true);
      final store = await build();

      expect(store.enabled, isFalse);
      expect(await store.excludedApps(), isEmpty);
      expect(store.loaded, isTrue, reason: 'the switch still works');
    });
  });

  group('excludedApps', () {
    Future<SplitTunnelStore> storeWithPicks({bool isAndroid = true}) async {
      final store = await build(isAndroid: isAndroid);
      await store.toggleApp('com.b');
      await store.toggleApp('com.a');
      await store.setEnabled(value: true);
      return store;
    }

    test('are sorted, so the same picks make the same config', () async {
      expect(await (await storeWithPicks()).excludedApps(), ['com.a', 'com.b']);
    });

    test('are none while the switch is off', () async {
      final store = await storeWithPicks();
      await store.setEnabled(value: false);

      expect(await store.excludedApps(), isEmpty);
    });

    test('are none on other platforms', () async {
      expect(await (await storeWithPicks(isAndroid: false)).excludedApps(), isEmpty);
    });

    test('are none once the remote flag is off, and the picks stay', () async {
      await storeWithPicks();
      when(remoteConfig.splitTunnelingEnabled).thenReturn(false);

      final store = await build();
      expect(await store.excludedApps(), isEmpty);
      expect(store.selected, {'com.a', 'com.b'});
    });

    test('leave out an uninstalled app until it is back', () async {
      final store = await storeWithPicks();
      stubInstalled({'com.b'});
      expect(await store.excludedApps(), ['com.b']);
      expect(store.selectedInstalled, {'com.b'});
      expect(store.selected, {'com.a', 'com.b'});

      stubInstalled({'com.a', 'com.b'});
      expect(await store.excludedApps(), ['com.a', 'com.b']);
    });

    group('while the installed apps are checked', () {
      /// What a connect leaves out when [change] comes before Android's answer.
      Future<List<String>> excludedAfter(Future<void> Function(SplitTunnelStore) change) async {
        final store = await storeWithPicks();
        final answer = Completer<List<String>>();
        when(installedApps.installed(any)).thenAnswer((_) => answer.future);
        final excluded = store.excludedApps();
        await pumpEventQueue();
        await change(store);
        answer.complete(['com.a', 'com.b']);
        return excluded;
      }

      test('a new pick is not left out unchecked', () async {
        expect(await excludedAfter((it) => it.toggleApp('com.gone')), ['com.a', 'com.b']);
      });

      test('an app taken back is not left out', () async {
        expect(await excludedAfter((it) => it.toggleApp('com.a')), ['com.b']);
      });

      test('switching off leaves out none', () async {
        expect(await excludedAfter((it) => it.setEnabled(value: false)), isEmpty);
      });

      test('signing out leaves out none', () async {
        expect(
          await excludedAfter((_) async => runInAction(() => signedIn.value = false)),
          isEmpty,
        );
      });
    });

    test('are none when Android cannot be asked, so everything stays in the VPN', () async {
      final store = await storeWithPicks();
      when(installedApps.installed(any)).thenThrow(PlatformException(code: 'x'));

      expect(await store.excludedApps(), isEmpty);
    });

    test('are none when Android does not answer, so a connect goes on', () async {
      final store = await storeWithPicks();
      when(installedApps.installed(any)).thenAnswer((_) => Completer<List<String>>().future);

      fakeAsync((async) {
        List<String>? excluded;
        store.excludedApps().then((it) => excluded = it).ignore();
        async.elapse(const Duration(seconds: 4));
        expect(excluded, isNull);
        async.elapse(const Duration(seconds: 1));
        expect(excluded, isEmpty);
      });
    });
  });

  group('needsReconnect', () {
    test('follows the picks against the running tunnel', () async {
      final store = await build();
      expect(store.needsReconnect, isFalse);

      await store.toggleApp('com.a');
      expect(store.needsReconnect, isFalse, reason: 'still off');

      await store.setEnabled(value: true);
      expect(store.needsReconnect, isTrue);

      store.onTunnelStart(await store.excludedApps());
      expect(store.needsReconnect, isFalse);

      await store.toggleApp('com.b');
      expect(store.needsReconnect, isTrue);
      await store.toggleApp('com.b');
      expect(store.needsReconnect, isFalse, reason: 'back to what runs');

      await store.setEnabled(value: false);
      expect(store.needsReconnect, isTrue);
    });

    test('the remote flag going off asks for one while the tunnel leaves apps out', () async {
      final store = await build();
      await store.setEnabled(value: true);
      await store.toggleApp('com.a');
      store.onTunnelStart(await store.excludedApps());

      when(remoteConfig.splitTunnelingEnabled).thenReturn(false);
      final restarted = await build();
      expect(restarted.isOn, isFalse);
      expect(restarted.needsReconnect, isTrue);

      restarted.onTunnelStart(await restarted.excludedApps());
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
    test('an app the tunnel leaves out that can no longer be picked asks for one', () async {
      final store = await build();
      await store.setEnabled(value: true);
      await store.toggleApp('com.a');
      await store.toggleApp('com.b');
      store.onTunnelStart(await store.excludedApps());

      stubInstalled({'com.b'});
      await store.loadApps();
      expect(store.needsReconnect, isTrue);
      expect((await build()).needsReconnect, isTrue, reason: 'also after a restart');

      store.onTunnelStart(await store.excludedApps());
      expect(store.needsReconnect, isFalse);
    });

    test('an app uninstalled before the connect does not ask for one after a restart', () async {
      stubInstalled({'com.b'});
      final store = await build();
      await store.setEnabled(value: true);
      await store.toggleApp('com.a');
      await store.toggleApp('com.b');
      store.onTunnelStart(await store.excludedApps());

      expect((await build()).needsReconnect, isFalse);
    });

    test('knows after a restart what the tunnel leaves out', () async {
      final store = await build();
      await store.setEnabled(value: true);
      await store.toggleApp('com.a');
      store.onTunnelStart(const ['com.a']);

      expect((await build()).needsReconnect, isFalse);
    });
  });

  group('loadApps', () {
    const apps = [
      InstalledApp(packageName: 'com.c', name: 'zebra'),
      InstalledApp(packageName: 'com.b', name: 'Banana'),
      InstalledApp(packageName: 'com.a', name: 'apple'),
    ];

    List<String> names(SplitTunnelStore store) => [
      for (final app in store.appsFuture!.value!) app.name,
    ];

    test('puts the picked apps first, then goes by name', () async {
      when(installedApps.launchable()).thenAnswer((_) async => apps);
      final store = await build();
      await store.toggleApp('com.c');

      await store.loadApps();
      expect(names(store), ['zebra', 'apple', 'Banana']);
    });

    test('keeps the rows in place while apps are toggled', () async {
      when(installedApps.launchable()).thenAnswer((_) async => apps);
      final store = await build();
      await store.loadApps();
      await store.toggleApp('com.c');

      expect(names(store), ['apple', 'Banana', 'zebra']);
    });

    test('a failure is left for the view, and a retry clears it', () async {
      when(installedApps.launchable()).thenAnswer((_) => Future.error(StateError('no')));
      final store = await build();
      await store.loadApps();
      expect(store.appsFuture!.status, FutureStatus.rejected);

      when(installedApps.launchable()).thenAnswer((_) async => apps);
      await store.loadApps();
      expect(store.appsFuture!.status, FutureStatus.fulfilled);
    });
  });

  group('icon', () {
    test('is read once', () async {
      final bytes = Uint8List.fromList([1]);
      when(installedApps.icon(any, size: anyNamed('size'))).thenAnswer((_) async => bytes);
      final store = await build();

      expect(await store.icon('com.a'), bytes);
      expect(await store.icon('com.a'), bytes);
      verify(installedApps.icon('com.a', size: anyNamed('size'))).called(1);
    });

    test('a failure leaves the row without one', () async {
      when(installedApps.icon(any, size: anyNamed('size')))
          .thenAnswer((_) => Future.error(PlatformException(code: 'x')));

      expect(await (await build()).icon('com.a'), isNull);
    });
  });
}
