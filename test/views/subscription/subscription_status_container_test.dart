import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mobx/mobx.dart' hide when;
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/generated/l10n.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/pages/subscription_plans_modal_page.dart';
import 'package:mysterium_vpn/pages/subscription_upgrade_modal_page.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:mysterium_vpn/stores/subscription_plans_store.dart';
import 'package:mysterium_vpn/stores/subscription_purchase_store.dart';
import 'package:mysterium_vpn/views/subscription/subscription_status_container.dart';
import 'package:mysterium_vpn/views/subscription/subscription_upgrade_view.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';

import '../../support/test_localizations.dart';
import 'subscription_status_container_test.mocks.dart';

/// A purchase store whose status a test can drive; the generated mock's getter is not observable.
class _DrivablePurchaseStore extends Fake implements SubscriptionPurchaseStore {
  final _status = Observable<SubscriptionStatus?>(null);
  int retries = 0;

  @override
  bool verificationPromptOpen = false;

  @override
  SubscriptionStatus? get subscriptionStatus => _status.value;

  @override
  Object? get subscriptionError => null;

  void emit(SubscriptionStatus status) => runInAction(() => _status.value = status);

  @override
  Future<void> retryVerificationProcess() async => retries++;
}

@GenerateNiceMocks([
  MockSpec<SubscriptionStore>(),
  MockSpec<SubscriptionPlansStore>(),
  MockSpec<SubscriptionPurchaseStore>(),
  MockSpec<AnalyticsStore>(),
  MockSpec<AuthSessionStore>(),
  MockSpec<PurchasableProduct>(),
])
void main() {
  late MockSubscriptionStore subscriptionStore;
  late MockSubscriptionPlansStore plansStore;
  late MockSubscriptionPurchaseStore purchaseStore;
  late MockAnalyticsStore analyticsStore;
  late MockAuthSessionStore authSession;

  void stubProducts(ObservableFuture<List<PurchasableProduct>> future) =>
      when(plansStore.future).thenAnswer((_) => future);

  setUp(() {
    subscriptionStore = MockSubscriptionStore();
    plansStore = MockSubscriptionPlansStore();
    purchaseStore = MockSubscriptionPurchaseStore();
    analyticsStore = MockAnalyticsStore();
    authSession = MockAuthSessionStore();

    when(subscriptionStore.subscriptionFuture)
        .thenAnswer((_) => ObservableFuture.value(Subscription.empty()));
    when(subscriptionStore.storeState).thenReturn(StoreState.notAvailable);
    when(subscriptionStore.subscriptionConfigFuture)
        .thenAnswer((_) => ObservableFuture.value(null));
    when(subscriptionStore.ensureSubscriptionConfigLoaded()).thenAnswer((_) async => null);
    when(plansStore.refresh()).thenAnswer((_) async => const []);
    when(authSession.isAuthenticated).thenReturn(false);
  });

  Future<void> pumpBody(
    WidgetTester tester,
    Widget body, {
    SubscriptionPurchaseStore? purchases,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          subscriptionStorePOD.overrideWithValue(subscriptionStore),
          subscriptionPlansStorePOD.overrideWithValue(plansStore),
          subscriptionPurchaseStorePOD.overrideWithValue(purchases ?? purchaseStore),
          analyticsStorePOD.overrideWithValue(analyticsStore),
          authSessionStorePOD.overrideWithValue(authSession),
        ],
        child: MaterialApp(
          theme: DesignSystem.lightTheme,
          locale: testLocale,
          localizationsDelegates: testLocalizationsDelegates,
          supportedLocales: testSupportedLocales,
          home: Scaffold(body: body),
        ),
      ),
    );
    // Lets the mount-time check run to completion.
    await tester.pump();
  }

  Future<void> pumpContainer(WidgetTester tester) =>
      pumpBody(tester, const SubscriptionStatusContainer(child: Text('plans')));

  // Never the subscription or config: on the Products tab their reload is what remounts this.
  group('on mount', () {
    testWidgets('reloads a failed list but leaves the subscription and config alone', (
      tester,
    ) async {
      stubProducts(ObservableFuture.error(Exception('subscription failed')));

      await pumpContainer(tester);

      verifyNever(subscriptionStore.refreshAll());
      verifyNever(subscriptionStore.ensureSubscriptionConfigLoaded());
      verify(plansStore.refresh()).called(1);
    });

    testWidgets('an empty list still loads a config that was never asked for', (tester) async {
      stubProducts(ObservableFuture.value(const []));

      await pumpContainer(tester);

      verify(subscriptionStore.ensureSubscriptionConfigLoaded()).called(1);
      verify(plansStore.refresh()).called(1);
    });

    testWidgets('an empty list does not refetch a config that failed', (tester) async {
      stubProducts(ObservableFuture.value(const []));
      when(subscriptionStore.subscriptionConfigFuture)
          .thenAnswer((_) => ObservableFuture.error(Exception('config failed')));

      await pumpContainer(tester);

      verifyNever(subscriptionStore.ensureSubscriptionConfigLoaded());
      verify(plansStore.refresh()).called(1);
    });

    testWidgets('leaves loaded products alone', (tester) async {
      when(subscriptionStore.storeState).thenReturn(StoreState.available);
      stubProducts(ObservableFuture.value([MockPurchasableProduct()]));

      await pumpContainer(tester);

      verifyNever(subscriptionStore.ensureSubscriptionConfigLoaded());
      verifyNever(plansStore.refresh());
    });

    testWidgets('a reload that fails again is not reported as an error', (tester) async {
      when(plansStore.refresh()).thenAnswer((_) => Future.error(Exception('store down')));
      for (final products in [
        ObservableFuture<List<PurchasableProduct>>.error(Exception('load failed')),
        ObservableFuture.value(const <PurchasableProduct>[]),
      ]) {
        stubProducts(products);

        await pumpContainer(tester);

        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('a failed existing-subscriber check is not reported as an error', (tester) async {
      when(authSession.isAuthenticated).thenReturn(true);
      when(subscriptionStore.hasShownExistingSubscriptionDialog).thenReturn(false);
      when(subscriptionStore.checkForExistingSubscriber())
          .thenAnswer((_) => Future.error(Exception('subscription failed')));
      stubProducts(ObservableFuture.value([MockPurchasableProduct()]));

      await pumpContainer(tester);

      verify(subscriptionStore.checkForExistingSubscriber()).called(1);
      expect(tester.takeException(), isNull);
    });
  });

  // Opening is the user's act, so that is where a failed subscription or config is retried.
  group('opening a purchase modal', () {
    Future<void> openModal(
      WidgetTester tester,
      Future<void> Function(BuildContext context) open,
    ) async {
      stubProducts(ObservableFuture.value(const []));
      when(plansStore.bestValueProducts).thenReturn(const []);
      await pumpBody(
        tester,
        Builder(
          builder: (context) =>
              TextButton(onPressed: () => open(context), child: const Text('open')),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    testWidgets('the upgrade modal retries a failed load', (tester) async {
      await openModal(tester, showSubscriptionUpgradeModalPage);

      verify(subscriptionStore.retryFailedLoad()).called(1);
    });

    testWidgets('the plans modal retries a failed load', (tester) async {
      await openModal(tester, showSubscriptionPlansModalPage);

      verify(subscriptionStore.retryFailedLoad()).called(1);
    });
  });

  group('the upgrade view', () {
    testWidgets('a retry that fails again is not thrown', (tester) async {
      final product = MockPurchasableProduct();
      when(subscriptionStore.storeState).thenReturn(StoreState.available);
      when(subscriptionStore.subscriptionFuture)
          .thenAnswer((_) => ObservableFuture.error(Exception('load failed')));
      when(subscriptionStore.refreshSubscription())
          .thenAnswer((_) => Future.error(Exception('again')));
      when(plansStore.bestValueProducts).thenReturn([product]);
      stubProducts(ObservableFuture.value([product]));

      await pumpBody(
        tester,
        SubscriptionStatusContainer(child: SubscriptionUpgradeView(onShowAllPlansPressed: () {})),
      );
      await tester.tap(find.text(S.current.retryBtn));
      await tester.pump();

      verify(subscriptionStore.refreshSubscription()).called(1);
      expect(tester.takeException(), isNull);
    });
  });

  group('a failed verification', () {
    // The Products tab's container stays mounted under the purchase modal's, so both react.
    testWidgets('prompts once however many containers are mounted', (tester) async {
      final purchases = _DrivablePurchaseStore();
      when(subscriptionStore.storeState).thenReturn(StoreState.available);
      stubProducts(ObservableFuture.value([MockPurchasableProduct()]));
      await pumpBody(
        tester,
        const Column(
          children: [
            Expanded(child: SubscriptionStatusContainer(child: Text('tab'))),
            Expanded(child: SubscriptionStatusContainer(child: Text('modal'))),
          ],
        ),
        purchases: purchases,
      );
      final prompt = find.text(S.current.subscriptionVerificationFailed);

      purchases.emit(SubscriptionStatus.verifyingError);
      await tester.pumpAndSettle();
      expect(prompt, findsOneWidget);

      await tester.tap(find.text(S.current.retryBtn));
      await tester.pumpAndSettle();
      expect(prompt, findsNothing);
      expect(purchases.retries, 1);

      // The retry fails too: one prompt again, not one more per container.
      purchases
        ..emit(SubscriptionStatus.verifying)
        ..emit(SubscriptionStatus.verifyingError);
      await tester.pumpAndSettle();
      expect(prompt, findsOneWidget);
    });

    // The modal page closes itself when a purchase ends; that pop must not take the prompt instead.
    testWidgets('keeps its prompt when the plans modal is open over the tab', (tester) async {
      final purchases = _DrivablePurchaseStore();
      when(subscriptionStore.storeState).thenReturn(StoreState.available);
      stubProducts(ObservableFuture.value([MockPurchasableProduct()]));
      when(plansStore.bestValueProducts).thenReturn(const []);
      await pumpBody(
        tester,
        Column(
          children: [
            const Expanded(child: SubscriptionStatusContainer(child: Text('tab'))),
            Builder(
              builder: (context) => TextButton(
                onPressed: () => showSubscriptionPlansModalPage(context),
                child: const Text('open'),
              ),
            ),
          ],
        ),
        purchases: purchases,
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      final prompt = find.text(S.current.subscriptionVerificationFailed);

      purchases.emit(SubscriptionStatus.verifyingError);
      await tester.pumpAndSettle();

      expect(prompt, findsOneWidget);
      await tester.tap(find.text(S.current.retryBtn));
      await tester.pumpAndSettle();
      expect(purchases.retries, 1);
    });
  });
}
