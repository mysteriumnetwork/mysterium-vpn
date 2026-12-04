import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:mobx/mobx.dart' hide when;
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/repositories/repositories.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:mysterium_vpn/stores/subscription_plans_store.dart';
import 'package:vpn_api/vpn_api.dart' hide Subscription;

import 'subscription_plans_store_test.mocks.dart';

@GenerateNiceMocks([
  MockSpec<SubscriptionRepository>(),
  MockSpec<SubscriptionStore>(),
  MockSpec<RemoteConfigStore>(),
  MockSpec<PurchasableProduct>(),
  MockSpec<SubscriptionPlanFeatures>(),
  MockSpec<InAppPurchase>(),
])
void main() {
  late MockSubscriptionRepository mockService;
  late MockSubscriptionStore mockSubscriptionStore;
  late MockRemoteConfigStore mockRemoteConfigStore;
  late MockInAppPurchase mockInAppPurchase;
  late PurchasableProduct planBasicMonthly;
  late PurchasableProduct planBasicAnnual;
  late PurchasableProduct planPlusMonthly;
  late PurchasableProduct planPlusAnnual;
  late SubscriptionPlanFeatures featuresBasic;
  late SubscriptionPlanFeatures featuresPlus;

  final loadedConfig = SubscriptionConfigResponse(
    gateways: [SubscriptionConfigResponseGatewaysInner(name: 'apple', enabled: true)],
    plans: [],
    countries: [],
    stripePublishableKey: '',
    stripeReturnUrl: '',
  );

  setUp(() {
    mockService = MockSubscriptionRepository();
    mockSubscriptionStore = MockSubscriptionStore();
    mockRemoteConfigStore = MockRemoteConfigStore();
    mockInAppPurchase = MockInAppPurchase();

    when(mockInAppPurchase.isAvailable()).thenAnswer((_) async => true);
    planBasicMonthly = MockPurchasableProduct();
    planBasicAnnual = MockPurchasableProduct();
    planPlusAnnual = MockPurchasableProduct();
    planPlusMonthly = MockPurchasableProduct();
    featuresBasic = MockSubscriptionPlanFeatures();
    featuresPlus = MockSubscriptionPlanFeatures();

    when(planBasicMonthly.id).thenReturn('plan_monthly_basic');
    when(planBasicMonthly.duration).thenReturn(1);

    when(planBasicAnnual.id).thenReturn('plan_yearly_basic');
    when(planBasicAnnual.duration).thenReturn(12);

    when(planPlusMonthly.id).thenReturn('plan_monthly_plus');
    when(planPlusMonthly.duration).thenReturn(1);

    when(planPlusAnnual.id).thenReturn('plan_yearly_plus');
    when(planPlusAnnual.duration).thenReturn(12);

    when(featuresBasic.planIds).thenReturn({'plan_monthly_basic', 'plan_yearly_basic'});
    when(featuresPlus.planIds).thenReturn({'plan_monthly_plus', 'plan_yearly_plus'});

    // Default: remote config future already fulfilled.
    when(mockRemoteConfigStore.configFuture).thenAnswer((_) => ObservableFuture.value(const {}));

    // Default: avoid constructor reaction inside SubscriptionPlansStore triggering refresh().
    when(mockSubscriptionStore.subscriptionFuture)
        .thenAnswer((_) => ObservableFuture.value(Subscription.empty()));

    when(mockSubscriptionStore.subscriptionConfigFuture)
        .thenAnswer((_) => ObservableFuture.value(loadedConfig));

    when(
      mockService.getProductsDetails(any, any),
    ).thenAnswer((_) async => [planBasicMonthly, planBasicAnnual, planPlusMonthly, planPlusAnnual]);

    // Default selectors.
    when(mockRemoteConfigStore.planFeatures).thenReturn(const <SubscriptionPlanFeatures>[]);
    when(mockRemoteConfigStore.plansBestValue).thenReturn(const <String>{});
  });

  SubscriptionPlansStore newStore() {
    final store = SubscriptionPlansStore(
      mockService,
      mockSubscriptionStore,
      mockRemoteConfigStore,
      mockInAppPurchase,
      testPlatformGateway: 'apple',
    );
    addTearDown(store.dispose);
    return store;
  }

  group('fetching', () {
    test('fetches all products successfully', () async {
      final store = SubscriptionPlansStore(
        mockService,
        mockSubscriptionStore,
        mockRemoteConfigStore,
        mockInAppPurchase,
        testPlatformGateway: 'apple',
      );

      final products = await store.future;

      expect(products.length, 4);
      expect(
        products,
        containsAll([planBasicMonthly, planBasicAnnual, planPlusMonthly, planPlusAnnual]),
      );

      verify(mockService.getProductsDetails(any, any)).called(1);
    });

    test('a store that was unavailable is asked again on the next load', () async {
      when(mockInAppPurchase.isAvailable()).thenAnswer((_) async => false);
      final store = newStore();
      expect(await store.future, isEmpty);

      when(mockInAppPurchase.isAvailable()).thenAnswer((_) async => true);

      expect(await store.refresh(), isNotEmpty);
    });

    test('a store that answered yes is not asked again', () async {
      final store = newStore();
      await store.future;
      await store.refresh();

      verify(mockInAppPurchase.isAvailable()).called(1);
    });

    test('returns empty list when store is not available', () async {
      when(mockInAppPurchase.isAvailable()).thenAnswer((_) async => false);

      final store = SubscriptionPlansStore(
        mockService,
        mockSubscriptionStore,
        mockRemoteConfigStore,
        mockInAppPurchase,
        testPlatformGateway: 'apple',
      );

      final products = await store.future;

      expect(products, isEmpty);
      verifyNever(mockService.getProductsDetails(any, any));
    });

    test('returns empty list when subscription config not available', () async {
      final store = SubscriptionPlansStore(
        mockService,
        mockSubscriptionStore,
        mockRemoteConfigStore,
        mockInAppPurchase,
        testPlatformGateway: 'apple',
      );

      when(mockSubscriptionStore.subscriptionConfigFuture)
          .thenAnswer((_) => ObservableFuture.value(null));

      final products = await store.future;

      expect(products, isEmpty);

      verifyNever(mockService.getProductsDetails(any, any));
    });
  });

  group('computed properties', () {
    test('products filters products based on remote config plan features', () async {
      when(mockRemoteConfigStore.planFeatures).thenReturn([featuresBasic, featuresPlus]);

      final store = SubscriptionPlansStore(
        mockService,
        mockSubscriptionStore,
        mockRemoteConfigStore,
        mockInAppPurchase,
        testPlatformGateway: 'apple',
      );

      await store.future;

      // access computed to ensure it reads the mocked future
      final result = store.products;

      expect(result, equals([planBasicMonthly, planBasicAnnual, planPlusMonthly, planPlusAnnual]));
    });

    test('monthlyProducts returns only monthly duration products', () async {
      when(mockRemoteConfigStore.planFeatures).thenReturn([featuresBasic, featuresPlus]);

      final store = SubscriptionPlansStore(
        mockService,
        mockSubscriptionStore,
        mockRemoteConfigStore,
        mockInAppPurchase,
        testPlatformGateway: 'apple',
      );

      await store.future;

      // access computed to ensure it reads the mocked future
      final result = store.monthlyProducts;

      expect(result, equals([planBasicMonthly, planPlusMonthly]));
    });

    test('annualProducts returns only annual duration products', () async {
      when(mockRemoteConfigStore.planFeatures).thenReturn([featuresBasic, featuresPlus]);

      final store = SubscriptionPlansStore(
        mockService,
        mockSubscriptionStore,
        mockRemoteConfigStore,
        mockInAppPurchase,
        testPlatformGateway: 'apple',
      );

      await store.future;

      // access computed to ensure it reads the mocked future
      final result = store.annualProducts;

      expect(result, equals([planBasicAnnual, planPlusAnnual]));
    });

    test('purchasedProduct returns product matching subscription planId', () async {
      when(mockSubscriptionStore.subscriptionFuture).thenAnswer(
        (_) => ObservableFuture.value(
          Subscription(
            planId: 'plan_monthly_plus',
            active: true,
            activeUntil: DateTime.now().add(const Duration(days: 30)),
            expired: false,
            recurring: true,
          ),
        ),
      );
      when(mockRemoteConfigStore.planFeatures).thenReturn([featuresBasic, featuresPlus]);

      final store = SubscriptionPlansStore(
        mockService,
        mockSubscriptionStore,
        mockRemoteConfigStore,
        mockInAppPurchase,
        testPlatformGateway: 'apple',
      );

      await store.future;

      // access computed to ensure it reads the mocked future
      final result = store.purchasedProduct;

      expect(result, equals(planPlusMonthly));
    });

    test('purchasedProduct returns null when no matching product found', () async {
      when(mockSubscriptionStore.subscriptionFuture).thenAnswer(
        (_) => ObservableFuture.value(
          Subscription(
            planId: 'non_existent_plan',
            active: true,
            activeUntil: DateTime.now().add(const Duration(days: 30)),
            expired: false,
            recurring: true,
          ),
        ),
      );
      when(mockRemoteConfigStore.planFeatures).thenReturn([featuresBasic, featuresPlus]);

      final store = SubscriptionPlansStore(
        mockService,
        mockSubscriptionStore,
        mockRemoteConfigStore,
        mockInAppPurchase,
        testPlatformGateway: 'apple',
      );

      await store.future;

      // access computed to ensure it reads the mocked future
      final result = store.purchasedProduct;

      expect(result, isNull);
    });

    test('findConfig returns correct plan features for a product', () async {
      when(mockRemoteConfigStore.planFeatures).thenReturn([featuresBasic, featuresPlus]);

      final store = SubscriptionPlansStore(
        mockService,
        mockSubscriptionStore,
        mockRemoteConfigStore,
        mockInAppPurchase,
        testPlatformGateway: 'apple',
      );

      final result = store.findConfig(planBasicMonthly);

      expect(result, equals(featuresBasic));
    });

    test('bestValueProducts returns products marked as best value', () async {
      when(mockRemoteConfigStore.planFeatures).thenReturn([featuresBasic, featuresPlus]);
      when(mockRemoteConfigStore.plansBestValue)
          .thenReturn({'plan_yearly_plus', 'plan_yearly_basic'});

      final store = SubscriptionPlansStore(
        mockService,
        mockSubscriptionStore,
        mockRemoteConfigStore,
        mockInAppPurchase,
        testPlatformGateway: 'apple',
      );

      await store.future;

      // access computed to ensure it reads the mocked future
      final result = store.bestValueProducts;

      expect(result, equals([planBasicAnnual, planPlusAnnual]));
    });
  });

  group('recovering from a failed load', () {
    /// A mock getter is not observable; these let the store's reactions see a swapped future.
    late Observable<ObservableFuture<SubscriptionConfigResponse?>> configFuture;
    late Observable<ObservableFuture<Subscription>> subscriptionFuture;

    void loadConfig() =>
        runInAction(() => configFuture.value = ObservableFuture.value(loadedConfig));

    setUp(() {
      configFuture = Observable(ObservableFuture.error(Exception('offline')));
      subscriptionFuture = Observable(ObservableFuture.value(Subscription.empty()));
      when(mockSubscriptionStore.subscriptionConfigFuture).thenAnswer((_) => configFuture.value);
      when(mockSubscriptionStore.subscriptionFuture).thenAnswer((_) => subscriptionFuture.value);
    });

    test('a failed config rejects the product list', () async {
      final store = newStore();

      await expectLater(store.future, throwsException);

      expect(store.future.status, FutureStatus.rejected);
    });

    test('reloads the products once the config becomes available', () async {
      final store = newStore();
      await expectLater(store.future, throwsException);

      loadConfig();
      await pumpEventQueue();

      expect(store.future.status, FutureStatus.fulfilled);
      expect(store.future.value, hasLength(4));
    });

    test('waits for the subscription as well as the config', () async {
      runInAction(() => subscriptionFuture.value = ObservableFuture.error(Exception('offline')));
      final store = newStore();
      await expectLater(store.future, throwsException);

      loadConfig();
      await pumpEventQueue();
      verifyNever(mockService.getProductsDetails(any, any));

      runInAction(() => subscriptionFuture.value = ObservableFuture.value(Subscription.empty()));
      await pumpEventQueue();

      expect(store.future.value, hasLength(4));
      verify(mockService.getProductsDetails(any, any)).called(1);
    });

    test('retries a load that was still waiting on the failed config', () async {
      final subscription = Completer<Subscription>();
      runInAction(() => subscriptionFuture.value = ObservableFuture(subscription.future));
      final store = newStore();
      final firstLoad = store.future;
      // Lets the load reach its inputs while the config is still the failed one.
      await pumpEventQueue();

      loadConfig();
      subscription.complete(Subscription.empty());
      await expectLater(firstLoad, throwsException);
      await pumpEventQueue();

      expect(store.future.status, FutureStatus.fulfilled);
      expect(store.future.value, hasLength(4));
      verify(mockService.getProductsDetails(any, any)).called(1);
    });

    test('reports loading while a failed load is retried', () async {
      final store = newStore();
      await expectLater(store.future, throwsException);

      final config = Completer<SubscriptionConfigResponse?>();
      runInAction(() => configFuture.value = ObservableFuture(config.future));
      final retry = store.refresh();

      expect(store.future.status, FutureStatus.pending);

      config.complete(loadedConfig);
      await retry;
    });

    test('does not repeat a retry that started with the recovery', () async {
      final store = newStore();
      await expectLater(store.future, throwsException);

      final config = Completer<SubscriptionConfigResponse?>();
      runInAction(() => configFuture.value = ObservableFuture(config.future));
      final retry = store.refresh();
      config.complete(loadedConfig);
      await retry;
      await pumpEventQueue();

      verify(mockService.getProductsDetails(any, any)).called(1);
    });

    test('a reload that fails after a plan change is not reported as an error', () async {
      newStore();

      runInAction(
        () => subscriptionFuture.value = ObservableFuture.value(
          Subscription(active: true, planId: 'plan_monthly_plus'),
        ),
      );

      await pumpEventQueue();
    });

    test('does not start a load nobody asked for', () async {
      newStore();

      loadConfig();
      await pumpEventQueue();

      verifyNever(mockService.getProductsDetails(any, any));
    });

    test('does not reload products that loaded with the config', () async {
      final pending = Completer<SubscriptionConfigResponse?>();
      runInAction(() => configFuture.value = ObservableFuture(pending.future));
      final store = newStore();
      final firstLoad = store.future;

      pending.complete(loadedConfig);
      await firstLoad;
      await pumpEventQueue();

      verify(mockService.getProductsDetails(any, any)).called(1);
    });
  });
}
