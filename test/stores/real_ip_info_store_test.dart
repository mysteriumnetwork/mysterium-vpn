import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobx/mobx.dart' show FutureStatus;
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/repositories/repositories.dart';
import 'package:mysterium_vpn/services/data/storage.dart';
import 'package:mysterium_vpn/services/services.dart';
import 'package:mysterium_vpn/stores/stores.dart';

import 'real_ip_info_store_test.mocks.dart';

/// Only the stamp the last run leaves behind while a tunnel is up matters here.
class _Settings extends Fake implements ConnectionSettingsRepository {
  DateTime? stamp;

  @override
  DateTime? connectedAt() => stamp;
}

@GenerateNiceMocks([
  MockSpec<ExternalApiService>(),
  MockSpec<SharedPreferenceService>(),
  MockSpec<VpnRepository>(),
  MockSpec<AnalyticsStore>(),
])
void main() {
  late MockExternalApiService api;
  late MockSharedPreferenceService preferences;
  // One per protocol: the repository asks each, since a plugin only knows its own tunnel.
  late MockVpnRepository wireguard;
  late MockVpnRepository otherProtocol;
  late MockAnalyticsStore analytics;
  late _Settings settings;

  const fetchedInfo = IPInfo(country: 'US', city: 'NY', ip: '1.1.1.1');
  const cachedInfo = IPInfo(country: 'CA', city: 'Toronto', ip: '2.2.2.2');

  setUp(() {
    api = MockExternalApiService();
    preferences = MockSharedPreferenceService();
    wireguard = MockVpnRepository();
    otherProtocol = MockVpnRepository();
    analytics = MockAnalyticsStore();
    settings = _Settings();

    when(api.getIPInfo()).thenAnswer((_) async => fetchedInfo);
    when(preferences.getIPInfo()).thenReturn(cachedInfo);
    when(preferences.setIPInfo(any)).thenAnswer((_) async {});
    when(wireguard.currentStatus()).thenAnswer((_) async => VpnConnectionStatus.disconnected);
    when(otherProtocol.currentStatus()).thenAnswer((_) async => VpnConnectionStatus.disconnected);
  });

  RealIPInfoStore newStore() => RealIPInfoStore(
    RestIpInfoRepository(
      api: api,
      preferences: preferences,
      settings: settings,
      tunnels: [wireguard, otherProtocol],
    ),
    analytics,
  );

  test('fetches fresh IP info when not connected to VPN', () async {
    final store = newStore();
    await store.infoFuture;

    expect(store.info, fetchedInfo);
    verify(api.getIPInfo()).called(1);
    verify(preferences.setIPInfo(fetchedInfo)).called(1);
  });

  test('returns cached IP info when connected to VPN', () async {
    when(wireguard.currentStatus()).thenAnswer((_) async => VpnConnectionStatus.connected);

    final store = newStore();
    await store.infoFuture;

    expect(store.info, cachedInfo);
    verifyNever(api.getIPInfo());
  });

  test('a tunnel on any protocol means the cached value, not a lookup', () async {
    when(otherProtocol.currentStatus()).thenAnswer((_) async => VpnConnectionStatus.connected);

    final store = newStore();
    await store.infoFuture;

    expect(store.info, cachedInfo);
    verifyNever(api.getIPInfo());
  });

  // At a cold start the plugins have not loaded the tunnel yet and read as disconnected.
  test(
    'a tunnel the last run left up means the cached value before any plugin knows of it',
    () async {
      settings.stamp = DateTime(2026, 12, 4);

      final store = newStore();
      await store.infoFuture;

      expect(store.info, cachedInfo);
      verifyNever(api.getIPInfo());
      verifyNever(preferences.setIPInfo(any));
    },
  );

  test('a tunnel that the app saw come up during the lookup discards it', () async {
    when(api.getIPInfo()).thenAnswer((_) async {
      settings.stamp = DateTime(2026, 12, 4);
      return fetchedInfo;
    });

    final store = newStore();
    await store.infoFuture;

    expect(store.info, cachedInfo);
    verifyNever(preferences.setIPInfo(any));
  });

  test('treats "unknown" status as disconnected (fetches fresh)', () async {
    when(wireguard.currentStatus()).thenAnswer((_) async => VpnConnectionStatus.unknown);

    final store = newStore();
    await store.infoFuture;

    verify(api.getIPInfo()).called(1);
  });

  test('a protocol with no plugin on this platform has no tunnel to report', () async {
    when(otherProtocol.currentStatus()).thenThrow(MissingPluginException());

    final store = newStore();
    await store.infoFuture;

    expect(store.info, fetchedInfo);
  });

  // Unreadable is not down: a lookup then could describe the exit node, and would be cached.
  test('a status read that fails means the cached value, not a lookup', () async {
    when(otherProtocol.currentStatus()).thenThrow(PlatformException(code: 'STATUS_FAILED'));

    final store = newStore();
    await store.infoFuture;

    expect(store.info, cachedInfo);
    verifyNever(api.getIPInfo());
    verifyNever(preferences.setIPInfo(any));
  });

  test('a status that never answers means the cached value, without holding the result', () {
    fakeAsync((async) {
      when(otherProtocol.currentStatus())
          .thenAnswer((_) => Completer<VpnConnectionStatus>().future);

      final store = newStore();
      async.elapse(const Duration(seconds: 5));

      expect(store.infoFuture.status, FutureStatus.fulfilled);
      expect(store.info, cachedInfo);
      verifyNever(api.getIPInfo());
    });
  });

  test('a status that turns unreadable during the lookup discards it', () async {
    var statusChecks = 0;
    when(otherProtocol.currentStatus()).thenAnswer((_) async {
      if (statusChecks++ > 0) {
        throw PlatformException(code: 'STATUS_FAILED');
      }
      return VpnConnectionStatus.disconnected;
    });

    final store = newStore();
    await store.infoFuture;

    expect(store.info, cachedInfo);
    verifyNever(preferences.setIPInfo(any));
  });

  test('reports countryUser as a user property after fetch', () async {
    final store = newStore();
    await store.infoFuture;
    // setUserProperty is called via unawaited — give it a microtask.
    await Future<void>.delayed(Duration.zero);

    verify(analytics.setUserProperty(any)).called(1);
  });

  test('refresh re-fetches IP info', () async {
    final store = newStore();
    await store.infoFuture;
    clearInteractions(api);

    await store.refresh();

    verify(api.getIPInfo()).called(1);
  });

  test('a lookup that found nothing keeps the last known value', () async {
    // That value is what a later launch under a tunnel has to go on.
    when(api.getIPInfo()).thenAnswer((_) async => null);

    final store = newStore();
    await store.infoFuture;

    expect(store.info, isNull);
    verifyNever(preferences.setIPInfo(any));
  });

  test('a lookup that a tunnel overtook is discarded for the last known value', () async {
    // Down when the lookup starts, up by the time it answers: the answer may describe the exit.
    var statusChecks = 0;
    when(wireguard.currentStatus()).thenAnswer(
      (_) async =>
          statusChecks++ == 0 ? VpnConnectionStatus.disconnected : VpnConnectionStatus.connected,
    );

    final store = newStore();
    await store.infoFuture;

    expect(store.info, cachedInfo);
    verifyNever(preferences.setIPInfo(any));
  });

  group('ensureLoaded', () {
    Future<RealIPInfoStore> storeAfterEmptyLookup() async {
      when(api.getIPInfo()).thenAnswer((_) async => null);
      final store = newStore();
      await store.infoFuture;
      clearInteractions(api);
      return store;
    }

    test('looks up again after a lookup that found nothing', () async {
      final store = await storeAfterEmptyLookup();
      expect(store.info, isNull);

      when(api.getIPInfo()).thenAnswer((_) async => fetchedInfo);
      expect(await store.ensureLoaded(), fetchedInfo);

      expect(store.info, fetchedInfo);
      verify(api.getIPInfo()).called(1);
    });

    test('looks up again after a lookup that threw', () async {
      when(preferences.setIPInfo(any)).thenAnswer((_) => Future.error(Exception('disk full')));
      final store = newStore();
      await expectLater(store.infoFuture, throwsException);

      when(preferences.setIPInfo(any)).thenAnswer((_) async {});
      expect(await store.ensureLoaded(), fetchedInfo);
      expect(store.info, fetchedInfo);
    });

    // Connect awaits infoFuture, so a slow retry must not turn it back into a pending one.
    test('leaves the settled lookup settled while it retries', () async {
      final store = await storeAfterEmptyLookup();
      final retry = Completer<IPInfo?>();
      when(api.getIPInfo()).thenAnswer((_) => retry.future);

      final retrying = store.ensureLoaded();
      await pumpEventQueue();
      expect(store.infoFuture.status, FutureStatus.fulfilled);
      expect(await store.infoFuture, isNull);

      retry.complete(fetchedInfo);
      expect(await retrying, fetchedInfo);
      expect(store.info, fetchedInfo);
    });

    test('a second call while a retry runs shares its lookup', () async {
      final store = await storeAfterEmptyLookup();
      final retry = Completer<IPInfo?>();
      when(api.getIPInfo()).thenAnswer((_) => retry.future);

      final first = store.ensureLoaded();
      final second = store.ensureLoaded();
      await pumpEventQueue();
      retry.complete(fetchedInfo);

      expect(await first, fetchedInfo);
      expect(await second, fetchedInfo);
      verify(api.getIPInfo()).called(1);
    });

    test('leaves a lookup that answered alone', () async {
      final store = newStore();
      await store.infoFuture;

      expect(await store.ensureLoaded(), fetchedInfo);

      verify(api.getIPInfo()).called(1);
    });

    test('joins a lookup that is still running', () async {
      final store = newStore();

      expect(await store.ensureLoaded(), fetchedInfo);

      verify(api.getIPInfo()).called(1);
    });
  });
}
