import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobx/mobx.dart' hide when;
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/repositories/repositories.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:mysterium_vpn/stores/subscription_config_store.dart';
import 'package:vpn_api/vpn_api.dart' hide Subscription;

import 'subscription_config_store_test.mocks.dart';

@GenerateNiceMocks([
  MockSpec<AuthSessionStore>(),
  MockSpec<SubscriptionRepository>(),
  MockSpec<SubscriptionConfigResponse>(),
  MockSpec<GetPlanResponse>(),
])
void main() {
  late MockAuthSessionStore session;
  late MockSubscriptionRepository service;

  late MockSubscriptionConfigResponse config;
  late MockGetPlanResponse plan;

  /// A mock getter is not observable; this lets the store's reaction see a token change.
  late Observable<String?> token;

  void setToken(String? value) => runInAction(() => token.value = value);

  void failFetch() =>
      when(service.fetchSubscriptionConfig()).thenAnswer((_) => Future.error(Exception('offline')));

  void succeedFetch() => when(service.fetchSubscriptionConfig()).thenAnswer((_) async => config);

  setUp(() {
    session = MockAuthSessionStore();
    service = MockSubscriptionRepository();
    config = MockSubscriptionConfigResponse();
    plan = MockGetPlanResponse();
    token = Observable<String?>(null);

    when(plan.id).thenReturn('plan_monthly');
    when(session.accessToken).thenAnswer((_) => token.value);
    succeedFetch();
    when(service.clearPendingTransactions()).thenAnswer((_) async {});
    when(service.fetchSubscriptionPlan()).thenAnswer((_) async => plan);
  });

  SubscriptionConfigStore newStore() {
    final store = SubscriptionConfigStore(session, service);
    addTearDown(store.dispose);
    return store;
  }

  /// Drains the queue first: a reaction fired from inside a store action is deferred.
  Future<void> settle(SubscriptionConfigStore store) async {
    await pumpEventQueue();
    try {
      await store.future;
    } catch (_) {}
  }

  test('ensureLoaded fetches and exposes the config', () async {
    final store = newStore();

    final result = await store.ensureLoaded();

    expect(result, config);
    expect(store.future.value, config);
    verify(service.fetchSubscriptionConfig()).called(1);
  });

  test('clearPendingTransactions errors are swallowed', () async {
    when(service.clearPendingTransactions())
        .thenAnswer((_) => Future.error(Exception('platform fail')));

    final store = newStore();
    await expectLater(store.ensureLoaded(), completes);
  });

  test('reaction to accessToken triggers a fetch', () async {
    setToken('token-1');
    final store = newStore();

    await store.future;

    expect(store.future.value, config);
    verify(service.fetchSubscriptionConfig()).called(1);
  });

  test('dispose disposes reactions without error', () async {
    final store = SubscriptionConfigStore(session, service);
    await store.dispose();
  });

  group('a loaded config', () {
    test('is not refetched by ensureLoaded', () async {
      final store = newStore();
      await store.ensureLoaded();

      final result = await store.ensureLoaded();

      expect(result, config);
      verify(service.fetchSubscriptionConfig()).called(1);
    });

    test('is kept, not refetched, when the access token rotates', () async {
      setToken('token-1');
      final store = newStore();
      await store.future;

      failFetch();
      setToken('token-2');
      await settle(store);

      expect(store.future.status, FutureStatus.fulfilled);
      expect(store.future.value, config);
      verify(service.fetchSubscriptionConfig()).called(1);
    });
  });

  group('a failed fetch', () {
    test('leaves the store rejected with no config', () async {
      failFetch();
      final store = newStore();

      await expectLater(store.ensureLoaded(), throwsException);

      expect(store.future.status, FutureStatus.rejected);
      expect(store.future.value, isNull);
    });

    test('is retried by ensureLoaded', () async {
      failFetch();
      final store = newStore();
      await expectLater(store.ensureLoaded(), throwsException);

      succeedFetch();
      final result = await store.ensureLoaded();

      expect(result, config);
      expect(store.future.status, FutureStatus.fulfilled);
      verify(service.fetchSubscriptionConfig()).called(2);
    });

    test('is retried when the access token rotates', () async {
      failFetch();
      setToken('token-1');
      final store = newStore();
      await settle(store);

      succeedFetch();
      setToken('token-2');
      await settle(store);

      expect(store.future.value, config);
      verify(service.fetchSubscriptionConfig()).called(2);
    });

    test('reports loading while the retry is in flight', () async {
      failFetch();
      final store = newStore();
      await expectLater(store.ensureLoaded(), throwsException);

      final pending = Completer<SubscriptionConfigResponse>();
      when(service.fetchSubscriptionConfig()).thenAnswer((_) => pending.future);
      final retry = store.ensureLoaded();

      expect(store.future.status, FutureStatus.pending);

      pending.complete(config);
      await retry;
    });
  });

  group('mockFailureStatus', () {
    test('drops the loaded config and reports a failure', () async {
      final store = newStore();
      await store.ensureLoaded();

      store.mockFailureStatus();

      expect(store.future.status, FutureStatus.rejected);
      expect(store.future.value, isNull);
    });

    test('is undone by the next retry', () async {
      final store = newStore();
      await store.ensureLoaded();
      store.mockFailureStatus();

      final result = await store.ensureLoaded();

      expect(result, config);
      expect(store.future.status, FutureStatus.fulfilled);
      verify(service.fetchSubscriptionConfig()).called(2);
    });
  });

  test('concurrent callers share one fetch', () async {
    final pending = Completer<SubscriptionConfigResponse>();
    when(service.fetchSubscriptionConfig()).thenAnswer((_) => pending.future);
    final store = newStore();

    final first = store.ensureLoaded();
    final second = store.ensureLoaded();
    pending.complete(config);

    expect(await first, config);
    expect(await second, config);
    verify(service.fetchSubscriptionConfig()).called(1);
  });
}
