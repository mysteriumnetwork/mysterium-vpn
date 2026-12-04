// File: test/stores/user_intents_store_test.dart
import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobx/mobx.dart' hide when;
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/services/services.dart';
import 'package:mysterium_vpn/stores/stores.dart';

import 'user_intents_store_test.mocks.dart';

@GenerateNiceMocks([
  MockSpec<ApiService>(),
  MockSpec<RealIPInfoStore>(),
  MockSpec<LocationsStore>(),
  MockSpec<RemoteConfigStore>(),
])
void main() {
  late MockApiService mockApi;
  late MockRealIPInfoStore mockRealIPInfo;
  late MockLocationsStore mockLocationsStore;
  late MockRemoteConfigStore mockRemoteConfigStore;

  const mockNewYorkIPInfo = IPInfo(ip: 'ip', country: 'US', city: 'new_york');

  UserIntentsStore buildStore() =>
      UserIntentsStore(mockApi, mockRealIPInfo, mockLocationsStore, mockRemoteConfigStore);

  setUp(() {
    mockApi = MockApiService();
    mockRealIPInfo = MockRealIPInfoStore();
    mockLocationsStore = MockLocationsStore();
    mockRemoteConfigStore = MockRemoteConfigStore();

    when(mockRemoteConfigStore.userIntentBlacklist).thenReturn(<UserIntent>{});
    when(mockRemoteConfigStore.userIntentsRefreshInterval).thenReturn(const Duration(minutes: 10));
  });

  group('Local intents', () {
    test('adds nearestLocation intent when country available', () async {
      when(mockRealIPInfo.infoFuture).thenAnswer((_) => ObservableFuture.value(mockNewYorkIPInfo));
      when(mockLocationsStore.countryCodes).thenReturn({'US', 'CA'});
      when(mockApi.fetchUserIntents()).thenAnswer((_) async => const <UserIntent>{});

      final store = buildStore();
      await store.intentsFuture;

      expect(store.intents, contains(UserIntent.nearestLocation));
    });

    test('no nearestLocation when country not available', () async {
      when(mockRealIPInfo.infoFuture).thenAnswer((_) => ObservableFuture.value(mockNewYorkIPInfo));
      when(mockLocationsStore.countryCodes).thenReturn({'CA'});
      when(mockApi.fetchUserIntents()).thenAnswer((_) async => const <UserIntent>{});

      final store = buildStore();
      await store.intentsFuture;

      expect(store.intents, isNot(contains(UserIntent.nearestLocation)));
    });

    test('no nearestLocation when country is available but the intent is blacklisted', () async {
      when(mockRealIPInfo.infoFuture).thenAnswer((_) => ObservableFuture.value(mockNewYorkIPInfo));
      when(mockLocationsStore.countryCodes).thenReturn({'US', 'CA'});
      when(mockApi.fetchUserIntents()).thenAnswer((_) async => const <UserIntent>{});
      when(mockRemoteConfigStore.userIntentBlacklist).thenReturn({UserIntent.nearestLocation});

      final store = buildStore();
      await store.intentsFuture;

      expect(store.intents, isNot(contains(UserIntent.nearestLocation)));
    });
  });

  group('Remote intents', () {
    test('first remote emission applied', () async {
      when(mockRealIPInfo.infoFuture).thenAnswer((_) => ObservableFuture.value(null));
      when(mockLocationsStore.countryCodes).thenReturn(<String>{});
      when(mockApi.fetchUserIntents()).thenAnswer((_) async => {UserIntent.p2p});

      final store = buildStore();
      await store.intentsFuture;

      expect(store.intents, contains(UserIntent.p2p));
    });
  });

  group('Union logic', () {
    test('remote + local merged', () async {
      when(mockRealIPInfo.infoFuture).thenAnswer((_) => ObservableFuture.value(mockNewYorkIPInfo));
      when(mockLocationsStore.countryCodes).thenReturn({'US'});
      when(mockApi.fetchUserIntents()).thenAnswer((_) async => {UserIntent.p2p});

      final store = buildStore();
      await store.intentsFuture;

      expect(store.intents, equals({UserIntent.nearestLocation, UserIntent.p2p}));
    });

    test('one side empty equals other', () async {
      when(mockRealIPInfo.infoFuture).thenAnswer((_) => ObservableFuture.value(null));
      when(mockLocationsStore.countryCodes).thenReturn(<String>{});
      when(mockApi.fetchUserIntents()).thenAnswer((_) async => {UserIntent.p2p});

      final store = buildStore();
      await store.intentsFuture;

      expect(store.intents, equals({UserIntent.p2p}));
    });
  });

  group('Loading state', () {
    test('isLoading true until first remote completes', () async {
      when(mockRealIPInfo.infoFuture).thenAnswer((_) => ObservableFuture.value(mockNewYorkIPInfo));
      when(mockLocationsStore.countryCodes).thenReturn({'US'});
      final remoteCompleter = Completer<Set<UserIntent>>();
      when(mockApi.fetchUserIntents()).thenAnswer((_) => remoteCompleter.future);

      final store = buildStore();
      expect(store.intentsFuture.status == FutureStatus.pending, isTrue);

      remoteCompleter.complete(<UserIntent>{});
      await store.intentsFuture;

      expect(store.intentsFuture.status == FutureStatus.pending, isFalse);
    });
  });

  group('Polling', () {
    setUp(() {
      when(mockRealIPInfo.infoFuture).thenAnswer((_) => ObservableFuture.value(null));
      when(mockLocationsStore.countryCodes).thenReturn(<String>{});
    });

    test('a failed first fetch does not stop the polling that recovers it', () {
      fakeAsync((async) {
        var calls = 0;
        when(mockApi.fetchUserIntents()).thenAnswer((_) async {
          if (calls++ == 0) {
            throw Exception('offline');
          }
          return {UserIntent.p2p};
        });

        final store = buildStore();
        expect(store.intentsFuture.status, FutureStatus.pending);
        async.flushMicrotasks();
        expect(store.intents, isEmpty);

        async.elapse(const Duration(minutes: 10));

        expect(store.intents, contains(UserIntent.p2p));
        store.dispose();
        async.flushMicrotasks();
      });
    });

    // Real timers: cancelling a generator mid-await is what this is about, and fake time hides it.
    test('disposing stops the poll even while its fetches are failing', () async {
      when(mockRemoteConfigStore.userIntentsRefreshInterval)
          .thenReturn(const Duration(milliseconds: 20));
      var calls = 0;
      when(mockApi.fetchUserIntents()).thenAnswer((_) async {
        if (calls++ > 0) {
          throw Exception('offline');
        }
        return {UserIntent.p2p};
      });
      final store = buildStore();
      await store.intentsFuture;
      await Future<void>.delayed(const Duration(milliseconds: 70));
      expect(calls, greaterThan(1));

      await store.dispose().timeout(const Duration(seconds: 1));
      final callsAtDispose = calls;
      await Future<void>.delayed(const Duration(milliseconds: 100));

      expect(calls, callsAtDispose);
    });

    test('a poll that fails keeps the last intents and the next one still runs', () {
      fakeAsync((async) {
        var calls = 0;
        when(mockApi.fetchUserIntents()).thenAnswer((_) async {
          if (calls++ == 1) {
            throw Exception('offline');
          }
          return {UserIntent.p2p};
        });

        final store = buildStore();
        expect(store.intentsFuture.status, FutureStatus.pending);
        async.flushMicrotasks();
        expect(store.intents, contains(UserIntent.p2p));

        async.elapse(const Duration(minutes: 10));
        expect(store.intents, contains(UserIntent.p2p));

        async.elapse(const Duration(minutes: 10));
        expect(calls, 3);
        store.dispose();
        async.flushMicrotasks();
      });
    });
  });
}
