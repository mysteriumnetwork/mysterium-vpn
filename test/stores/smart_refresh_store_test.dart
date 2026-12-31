import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobx/mobx.dart' hide when;
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/stores/smart_refresh_store.dart';

import '../support/mocks.dart';

void main() {
  late MockLocationsStore locations;
  late MockSubscriptionStore subscriptions;
  late MockAuthSessionStore authSession;
  late MockTermsConditionsStore termsConditions;
  late MockRealIPInfoStore realIPInfo;
  late MockTalker logger;

  /// Indirection so a test can swap the store's future and have the plan
  /// reaction observe it — a mock getter is not itself observable.
  late Observable<ObservableFuture<Subscription>> subscriptionFuture;

  void emitSubscription(Subscription? subscription) => runInAction(
    () => subscriptionFuture.value = subscription == null
        ? ObservableFuture(Completer<Subscription>().future)
        : ObservableFuture.value(subscription),
  );

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    locations = MockLocationsStore();
    subscriptions = MockSubscriptionStore();
    authSession = MockAuthSessionStore();
    termsConditions = MockTermsConditionsStore();
    realIPInfo = MockRealIPInfoStore();
    logger = MockTalker();

    subscriptionFuture = Observable(ObservableFuture(Completer<Subscription>().future));
    when(subscriptions.subscriptionFuture).thenAnswer((_) => subscriptionFuture.value);
    when(locations.refreshAll(invalidate: anyNamed('invalidate'))).thenAnswer((_) async {});
    when(authSession.isAuthenticated).thenReturn(false);
    when(subscriptions.refreshSubscription(force: anyNamed('force')))
        .thenAnswer((_) async => Subscription.empty());
    when(termsConditions.checkForUpdatedTermsConditions()).thenAnswer((_) async {});
  });

  SmartRefreshStore buildStore() {
    final store = SmartRefreshStore(
      locations,
      subscriptions,
      authSession,
      termsConditions,
      realIPInfo,
      logger,
    );
    addTearDown(store.dispose);
    return store;
  }

  test('constructs and disposes cleanly', () async {
    final store = SmartRefreshStore(
      locations,
      subscriptions,
      authSession,
      termsConditions,
      realIPInfo,
      logger,
    );
    await store.dispose();
  });

  test('resume refresh calls refreshSubscription(force: true)', () async {
    final store = buildStore();

    await store.refreshSubscriptionOnResume();

    verify(subscriptions.refreshSubscription(force: true)).called(1);
  });

  test('resume refresh logs errors without rethrowing', () async {
    final error = Exception('offline');
    when(subscriptions.refreshSubscription(force: anyNamed('force')))
        .thenAnswer((_) async => throw error);

    final store = buildStore();

    await store.refreshSubscriptionOnResume();

    verify(logger.handle(error, any)).called(1);
  });

  test('resume retries the subscription config for a signed-in user', () async {
    when(authSession.isAuthenticated).thenReturn(true);
    final store = buildStore();

    await store.refreshSubscriptionOnResume();

    verify(subscriptions.ensureSubscriptionConfigLoaded()).called(1);
  });

  test('resume leaves the subscription config alone when signed out', () async {
    final store = buildStore();

    await store.refreshSubscriptionOnResume();

    verifyNever(subscriptions.ensureSubscriptionConfigLoaded());
  });

  test('resume retries the config even when the subscription refresh fails', () async {
    when(authSession.isAuthenticated).thenReturn(true);
    when(subscriptions.refreshSubscription(force: anyNamed('force')))
        .thenAnswer((_) async => throw Exception('offline'));
    final store = buildStore();

    await store.refreshSubscriptionOnResume();

    verify(subscriptions.ensureSubscriptionConfigLoaded()).called(1);
  });

  group('plan changes', () {
    /// The reaction is debounced by 200ms.
    Future<void> settle(WidgetTester tester) => tester.pump(const Duration(milliseconds: 300));

    testWidgets('the first resolved plan does not refetch locations', (tester) async {
      buildStore();

      emitSubscription(Subscription(active: true, planId: 'pro'));
      await settle(tester);

      verifyNever(locations.refreshAll(invalidate: anyNamed('invalidate')));
    });

    testWidgets('detects a plan change when the subscription loaded before construction', (
      tester,
    ) async {
      // Deferred init can construct this store after the subscription resolved;
      // the baseline has to come from the current value, not the first event.
      emitSubscription(Subscription(active: true, planId: 'pro'));
      buildStore();

      emitSubscription(Subscription(active: true, planId: 'ultra'));
      await settle(tester);

      verify(locations.refreshAll(invalidate: argThat(isFalse, named: 'invalidate'))).called(1);
    });

    testWidgets('a plan change refetches locations', (tester) async {
      buildStore();

      emitSubscription(Subscription(active: true, planId: 'pro'));
      await settle(tester);
      emitSubscription(Subscription(active: true, planId: 'ultra'));
      await settle(tester);

      verify(locations.refreshAll(invalidate: argThat(isFalse, named: 'invalidate'))).called(1);
    });

    testWidgets('subscribing with no previous plan refetches locations', (tester) async {
      buildStore();

      // A loaded subscription with no plan reports a null planId, same as an
      // unresolved one — only the first of these two may be treated as a load.
      emitSubscription(Subscription.empty());
      await settle(tester);
      emitSubscription(Subscription(active: true, planId: 'pro'));
      await settle(tester);

      verify(locations.refreshAll(invalidate: argThat(isFalse, named: 'invalidate'))).called(1);
    });

    testWidgets('reloading the same plan does not refetch locations', (tester) async {
      buildStore();

      emitSubscription(Subscription(active: true, planId: 'pro'));
      await settle(tester);
      emitSubscription(null);
      await settle(tester);
      emitSubscription(Subscription(active: true, planId: 'pro'));
      await settle(tester);

      verifyNever(locations.refreshAll(invalidate: anyNamed('invalidate')));
    });
  });

  testWidgets('resume checks terms after the debounce', (tester) async {
    // Cold start is excluded now, so the app has to have left first.
    buildStore()
      ..didChangeAppLifecycleState(AppLifecycleState.paused)
      ..didChangeAppLifecycleState(AppLifecycleState.resumed);
    verifyNever(termsConditions.checkForUpdatedTermsConditions());

    await tester.pump(const Duration(milliseconds: 500));

    // Both must fire without a further frame: a post-frame hop would hang on a
    // static page, and only the terms call would catch a regression otherwise.
    verify(termsConditions.checkForUpdatedTermsConditions()).called(1);
    verify(subscriptions.refreshSubscription(force: true)).called(1);
  });

  testWidgets('resume refreshes stale locations at once', (tester) async {
    final store = buildStore();
    verifyNever(locations.refreshStale());

    store
      ..didChangeAppLifecycleState(AppLifecycleState.paused)
      ..didChangeAppLifecycleState(AppLifecycleState.resumed);

    verify(locations.refreshStale()).called(1);
    await tester.pump(const Duration(milliseconds: 500));
  });

  testWidgets('a cold start leaves locations to their launch fetch', (tester) async {
    buildStore().didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.pump(const Duration(milliseconds: 500));

    verifyNever(locations.refreshStale());
  });

  testWidgets('resume asks again for a real-IP lookup that found nothing', (tester) async {
    buildStore()
      ..didChangeAppLifecycleState(AppLifecycleState.paused)
      ..didChangeAppLifecycleState(AppLifecycleState.resumed);
    verifyNever(realIPInfo.ensureLoaded());

    await tester.pump(const Duration(milliseconds: 500));

    verify(realIPInfo.ensureLoaded()).called(1);
  });

  testWidgets('a real-IP lookup that fails again on resume is not thrown', (tester) async {
    when(realIPInfo.ensureLoaded()).thenAnswer((_) => Future.error(Exception('still offline')));
    buildStore()
      ..didChangeAppLifecycleState(AppLifecycleState.paused)
      ..didChangeAppLifecycleState(AppLifecycleState.resumed);

    await tester.pump(const Duration(milliseconds: 500));

    expect(tester.takeException(), isNull);
  });
}
