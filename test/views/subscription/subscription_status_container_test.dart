import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mobx/mobx.dart' hide when;
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:mysterium_vpn/stores/subscription_plans_store.dart';
import 'package:mysterium_vpn/stores/subscription_purchase_store.dart';
import 'package:mysterium_vpn/views/subscription/subscription_status_container.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';

import '../../support/test_localizations.dart';
import 'subscription_status_container_test.mocks.dart';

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
    when(subscriptionStore.ensureSubscriptionConfigLoaded()).thenAnswer((_) async => null);
    when(plansStore.refresh()).thenAnswer((_) async => const []);
    when(authSession.isAuthenticated).thenReturn(false);
  });

  Future<void> pumpContainer(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          subscriptionStorePOD.overrideWithValue(subscriptionStore),
          subscriptionPlansStorePOD.overrideWithValue(plansStore),
          subscriptionPurchaseStorePOD.overrideWithValue(purchaseStore),
          analyticsStorePOD.overrideWithValue(analyticsStore),
          authSessionStorePOD.overrideWithValue(authSession),
        ],
        child: MaterialApp(
          theme: DesignSystem.lightTheme,
          locale: testLocale,
          localizationsDelegates: testLocalizationsDelegates,
          supportedLocales: testSupportedLocales,
          home: const Scaffold(body: SubscriptionStatusContainer(child: Text('plans'))),
        ),
      ),
    );
    // Lets the mount-time check run to completion.
    await tester.pump();
  }

  group('on mount', () {
    testWidgets('recovers like the retry button when the products failed to load', (tester) async {
      stubProducts(ObservableFuture.error(Exception('config failed')));

      await pumpContainer(tester);

      verify(subscriptionStore.refreshAll()).called(1);
      verify(plansStore.refresh()).called(1);
    });

    testWidgets('loads the config and reloads when there are no products', (tester) async {
      stubProducts(ObservableFuture.value(const []));

      await pumpContainer(tester);

      verify(subscriptionStore.ensureSubscriptionConfigLoaded()).called(1);
      verify(plansStore.refresh()).called(1);
    });

    testWidgets('leaves loaded products alone', (tester) async {
      when(subscriptionStore.storeState).thenReturn(StoreState.available);
      stubProducts(ObservableFuture.value([MockPurchasableProduct()]));

      await pumpContainer(tester);

      verifyNever(subscriptionStore.ensureSubscriptionConfigLoaded());
      verifyNever(subscriptionStore.refreshAll());
      verifyNever(plansStore.refresh());
    });

    testWidgets('a recovery that fails again is not reported as an error', (tester) async {
      stubProducts(ObservableFuture.error(Exception('config failed')));
      when(subscriptionStore.refreshAll()).thenAnswer((_) => Future.error(Exception('offline')));
      when(plansStore.refresh()).thenAnswer((_) => Future.error(Exception('offline')));

      await pumpContainer(tester);

      expect(tester.takeException(), isNull);
    });

    testWidgets('a failed reload of an empty list does not refetch the subscription', (
      tester,
    ) async {
      stubProducts(ObservableFuture.value(const []));
      when(plansStore.refresh()).thenAnswer((_) => Future.error(Exception('store down')));

      await pumpContainer(tester);

      expect(tester.takeException(), isNull);
      verifyNever(subscriptionStore.refreshAll());
    });
  });
}
