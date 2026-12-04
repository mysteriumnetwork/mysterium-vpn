import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:mobx/mobx.dart' hide when;
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/exceptions/subscription_required_exception.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/repositories/repositories.dart';
import 'package:mysterium_vpn/services/data/storage.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:mysterium_vpn/stores/subscription_plans_store.dart';
import 'package:mysterium_vpn/stores/subscription_purchase_store.dart';
import 'package:talker/talker.dart';

import 'subscription_purchase_store_test.mocks.dart';

@GenerateNiceMocks([
  MockSpec<InAppPurchase>(),
  MockSpec<SecureStorageService>(),
  MockSpec<SubscriptionRepository>(),
  MockSpec<Talker>(),
  MockSpec<AnalyticsStore>(),
  MockSpec<AuthSessionStore>(),
  MockSpec<SubscriptionStore>(),
  MockSpec<SubscriptionPlansStore>(),
  MockSpec<ProductDetails>(),
  MockSpec<PurchasableProduct>(),
])
void main() {
  late MockInAppPurchase inAppPurchase;
  late MockSubscriptionRepository service;
  late MockTalker logger;
  late MockAnalyticsStore analytics;
  late MockAuthSessionStore session;
  late MockSubscriptionStore subscriptions;
  late MockSubscriptionPlansStore plans;
  late SubscriptionPurchaseStore store;

  late MockProductDetails productDetails;

  final user = AuthUser(userId: 'u1', username: 'u@e.com');
  final activeSub = Subscription(
    active: true,
    planId: 'plan_monthly',
    gateway: 'stripe',
    expired: false,
    recurring: true,
  );
  final inactiveSub = Subscription(active: false, expired: false, recurring: false);

  SubscriptionPurchaseStore buildStore({
    SubscriptionManagementMode mode = SubscriptionManagementMode.appStore,
  }) => SubscriptionPurchaseStore(
    inAppPurchase,
    service,
    logger,
    analytics,
    session,
    subscriptions,
    plans,
    managementMode: () => mode,
  );

  setUp(() {
    inAppPurchase = MockInAppPurchase();
    service = MockSubscriptionRepository();
    logger = MockTalker();
    analytics = MockAnalyticsStore();
    session = MockAuthSessionStore();
    subscriptions = MockSubscriptionStore();
    plans = MockSubscriptionPlansStore();
    productDetails = MockProductDetails();

    when(productDetails.id).thenReturn('plan_monthly');
    when(productDetails.rawPrice).thenReturn(9.99);
    when(productDetails.currencyCode).thenReturn('USD');

    // Construction subscribes to purchaseStream — provide an empty stream.
    when(inAppPurchase.purchaseStream).thenAnswer((_) => const Stream.empty());

    when(session.userFuture).thenAnswer((_) => ObservableFuture.value(user));
    when(subscriptions.subscriptionFuture).thenAnswer((_) => ObservableFuture.value(activeSub));
    when(plans.future).thenAnswer((_) => ObservableFuture.value(<PurchasableProduct>[]));
    when(plans.refresh()).thenAnswer((_) async => <PurchasableProduct>[]);

    when(
      service.subscribeToPackage(
        productDetails: anyNamed('productDetails'),
        purchasedProductId: anyNamed('purchasedProductId'),
        userId: anyNamed('userId'),
      ),
    ).thenAnswer((_) async {});
    when(service.clearPendingTransactions()).thenAnswer((_) async {});

    store = buildStore();
  });

  group('subscribeToPackage', () {
    test('happy path: invokes service and clears status', () async {
      await store.subscribeToPackage(product: productDetails);

      verify(
        service.subscribeToPackage(
          productDetails: productDetails,
          purchasedProductId: anyNamed('purchasedProductId'),
          userId: 'u1',
        ),
      ).called(1);
      verify(analytics.logEvent(AnalyticsEvent.returnStore, parameters: anyNamed('parameters')))
          .called(1);
      expect(store.subscriptionStatus, isNull);
    });

    test('storekit2 cancellation sets status to canceled', () async {
      when(
        service.subscribeToPackage(
          productDetails: anyNamed('productDetails'),
          purchasedProductId: anyNamed('purchasedProductId'),
          userId: anyNamed('userId'),
        ),
      ).thenThrow(PlatformException(code: 'storekit2_purchase_cancelled'));

      await store.subscribeToPackage(product: productDetails);

      expect(store.subscriptionStatus, SubscriptionStatus.canceled);
      verifyNever(service.clearPendingTransactions());
    });

    test('generic error sets status to error and logs', () async {
      when(
        service.subscribeToPackage(
          productDetails: anyNamed('productDetails'),
          purchasedProductId: anyNamed('purchasedProductId'),
          userId: anyNamed('userId'),
        ),
      ).thenThrow(Exception('network'));

      await store.subscribeToPackage(product: productDetails);

      expect(store.subscriptionStatus, SubscriptionStatus.error);
      expect(store.subscriptionError, isA<Exception>());
      verify(service.clearPendingTransactions()).called(1);
      verify(
        analytics.logEvent(AnalyticsEvent.subscriptionError, parameters: anyNamed('parameters')),
      ).called(1);
    });
  });

  group('redeemCode', () {
    test('returns silently on non-iOS hosts and skips analytics', () async {
      // Tests run on the host (macOS / linux), so Platform.isIOS is false and
      // the method is expected to short-circuit.
      await store.redeemCode();

      verifyNever(analytics.logEvent(AnalyticsEvent.redeemOpen));
      verifyNever(analytics.logEvent(AnalyticsEvent.redeemCodeOpenSuccess));
    });
  });

  group('retryVerificationProcess', () {
    test('returns silently when there is no last purchase', () async {
      await store.retryVerificationProcess();

      verifyNever(subscriptions.updateSubscription(any));
    });

    // A purchase whose first verification failed: the state that offers the retry.
    Future<SubscriptionPurchaseStore> storeAwaitingRetry() async {
      final purchases = StreamController<List<PurchaseDetails>>();
      addTearDown(purchases.close);
      when(inAppPurchase.purchaseStream).thenAnswer((_) => purchases.stream);
      final product = MockPurchasableProduct();
      when(product.id).thenReturn('plan_monthly');
      when(product.productDetails).thenReturn(productDetails);
      when(product.duration).thenReturn(1);
      when(plans.future).thenAnswer((_) => ObservableFuture.value(<PurchasableProduct>[product]));
      when(session.user).thenReturn(user);
      when(subscriptions.updateSubscription(any))
          .thenAnswer((_) => Future.error(Exception('verification down')));
      final retrying = buildStore();
      addTearDown(retrying.dispose);

      purchases.add([
        PurchaseDetails(
          purchaseID: 'tx-1',
          productID: 'plan_monthly',
          verificationData: PurchaseVerificationData(
            localVerificationData: 'local',
            serverVerificationData: 'server',
            source: 'test',
          ),
          transactionDate: null,
          status: PurchaseStatus.purchased,
        ),
      ]);
      await pumpEventQueue();
      expect(retrying.subscriptionStatus, SubscriptionStatus.verifyingError);
      clearInteractions(logger);
      clearInteractions(subscriptions);
      return retrying;
    }

    List<SubscriptionStatus?> recordStatuses(SubscriptionPurchaseStore store) {
      final statuses = <SubscriptionStatus?>[];
      addTearDown(reaction((_) => store.subscriptionStatus, statuses.add).call);
      return statuses;
    }

    test('a retry that fails again passes through verifying, so the failure shows again', () async {
      final retrying = await storeAwaitingRetry();
      final statuses = recordStatuses(retrying);

      await retrying.retryVerificationProcess();
      await pumpEventQueue();

      expect(statuses, [SubscriptionStatus.verifying, SubscriptionStatus.verifyingError]);
      verify(subscriptions.updateSubscription(any)).called(1);
      verify(logger.handle(any, any)).called(1);
    });

    test('a retry that succeeds settles as purchased', () async {
      final retrying = await storeAwaitingRetry();
      final statuses = recordStatuses(retrying);
      when(subscriptions.updateSubscription(any)).thenAnswer((_) async => activeSub);

      await retrying.retryVerificationProcess();
      await pumpEventQueue();

      expect(statuses, [SubscriptionStatus.verifying, SubscriptionStatus.purchased]);
      verify(service.savePaymentInfo(email: user.username, activeUntil: anyNamed('activeUntil')))
          .called(1);
    });

    test('a retry that verifies but finds no active plan asks again', () async {
      final retrying = await storeAwaitingRetry();
      final statuses = recordStatuses(retrying);
      when(subscriptions.updateSubscription(any)).thenAnswer((_) async => inactiveSub);
      when(subscriptions.subscriptionFuture).thenAnswer((_) => ObservableFuture.value(inactiveSub));

      await retrying.retryVerificationProcess();
      await pumpEventQueue();

      expect(statuses, [SubscriptionStatus.verifying, SubscriptionStatus.notVerified]);
    });

    test('a retry already running is not started a second time', () async {
      final retrying = await storeAwaitingRetry();
      final verification = Completer<Subscription>();
      when(subscriptions.updateSubscription(any)).thenAnswer((_) => verification.future);

      final first = retrying.retryVerificationProcess();
      await pumpEventQueue();
      await retrying.retryVerificationProcess();
      verification.complete(activeSub);
      await first;

      verify(subscriptions.updateSubscription(any)).called(1);
    });

    test('a retry with no product to name the plan fails without calling the backend', () async {
      final retrying = await storeAwaitingRetry();
      final statuses = recordStatuses(retrying);
      when(plans.future).thenAnswer((_) => ObservableFuture.value(<PurchasableProduct>[]));

      await retrying.retryVerificationProcess();
      await pumpEventQueue();

      expect(statuses, [SubscriptionStatus.verifying, SubscriptionStatus.verifyingError]);
      verifyNever(subscriptions.updateSubscription(any));
    });

    test('a retry that cannot load the products ends failed, not stuck verifying', () async {
      final retrying = await storeAwaitingRetry();
      when(plans.future).thenAnswer((_) => ObservableFuture.error(Exception('products down')));

      await retrying.retryVerificationProcess();
      await pumpEventQueue();

      expect(retrying.subscriptionStatus, SubscriptionStatus.verifyingError);
      verifyNever(subscriptions.updateSubscription(any));
    });
  });

  group('manageSubscription', () {
    test('on Apple platforms it routes through the purchase flow', () async {
      final product = MockPurchasableProduct();
      when(product.id).thenReturn('plan_monthly');
      when(product.productDetails).thenReturn(productDetails);
      when(plans.future).thenAnswer((_) => ObservableFuture.value([product]));

      await buildStore().manageSubscription();

      verify(
        service.subscribeToPackage(
          productDetails: productDetails,
          userId: 'u1',
          purchasedProductId: null,
        ),
      ).called(1);
    });

    test('on Android it opens the Play Store subscriptions page', () async {
      final product = MockPurchasableProduct();
      when(product.id).thenReturn('plan_monthly');
      when(product.productDetails).thenReturn(productDetails);
      when(plans.future).thenAnswer((_) => ObservableFuture.value([product]));
      when(
        service.androidManageSubscriptionUrl(any),
      ).thenAnswer((_) async => Uri.parse('https://play.google.com/store/account/subscriptions'));

      await buildStore(mode: SubscriptionManagementMode.playStore).manageSubscription();

      verify(service.androidManageSubscriptionUrl('plan_monthly')).called(1);
      verifyNever(
        service.subscribeToPackage(
          productDetails: anyNamed('productDetails'),
          userId: anyNamed('userId'),
          purchasedProductId: anyNamed('purchasedProductId'),
        ),
      );
    });

    test('on Windows and Linux it does nothing rather than throwing', () async {
      final product = MockPurchasableProduct();
      when(product.id).thenReturn('plan_monthly');
      when(product.productDetails).thenReturn(productDetails);
      when(plans.future).thenAnswer((_) => ObservableFuture.value([product]));

      await expectLater(
        buildStore(mode: SubscriptionManagementMode.unsupported).manageSubscription(),
        completes,
      );

      verifyNever(
        service.subscribeToPackage(
          productDetails: anyNamed('productDetails'),
          userId: anyNamed('userId'),
          purchasedProductId: anyNamed('purchasedProductId'),
        ),
      );
      verifyNever(service.androidManageSubscriptionUrl(any));
    });

    test('throws SubscriptionRequiredException when not subscribed', () async {
      when(subscriptions.subscriptionFuture).thenAnswer((_) => ObservableFuture.value(inactiveSub));

      await expectLater(store.manageSubscription(), throwsA(isA<SubscriptionRequiredException>()));
      verifyNever(
        service.subscribeToPackage(
          productDetails: anyNamed('productDetails'),
          userId: anyNamed('userId'),
          purchasedProductId: anyNamed('purchasedProductId'),
        ),
      );
    });

    test('throws SubscriptionRequiredException when plan not in catalog', () async {
      when(plans.future).thenAnswer((_) => ObservableFuture.value(<PurchasableProduct>[]));
      when(plans.refresh()).thenAnswer((_) async => <PurchasableProduct>[]);

      await expectLater(store.manageSubscription(), throwsA(isA<SubscriptionRequiredException>()));
    });

    test('storekit2 cancellation is swallowed (no rethrow)', () async {
      final product = MockPurchasableProduct();
      when(product.id).thenReturn('plan_monthly');
      when(product.productDetails).thenReturn(productDetails);
      when(plans.future).thenAnswer((_) => ObservableFuture.value([product]));
      when(
        service.subscribeToPackage(
          productDetails: anyNamed('productDetails'),
          userId: anyNamed('userId'),
          purchasedProductId: anyNamed('purchasedProductId'),
        ),
      ).thenThrow(PlatformException(code: 'storekit2_purchase_cancelled'));

      await expectLater(store.manageSubscription(), completes);
    });

    test('rethrows other errors', () async {
      final product = MockPurchasableProduct();
      when(product.id).thenReturn('plan_monthly');
      when(product.productDetails).thenReturn(productDetails);
      when(plans.future).thenAnswer((_) => ObservableFuture.value([product]));
      when(
        service.subscribeToPackage(
          productDetails: anyNamed('productDetails'),
          userId: anyNamed('userId'),
          purchasedProductId: anyNamed('purchasedProductId'),
        ),
      ).thenThrow(Exception('boom'));

      await expectLater(store.manageSubscription(), throwsA(isA<Exception>()));
    });
  });
}
