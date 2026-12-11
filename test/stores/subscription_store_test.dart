// dart
import 'dart:async';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobx/mobx.dart' hide when;
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/env.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/repositories/repositories.dart';
import 'package:mysterium_vpn/services/data/storage.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:mysterium_vpn/stores/subscription_config_store.dart';
import 'package:vpn_api/vpn_api.dart' as vpn_api;

import 'subscription_store_test.mocks.dart';

IosDeviceInfo _mockIosDeviceInfo({String systemVersion = '17.0'}) => IosDeviceInfo.fromMap({
  'name': 'Test iPhone',
  'systemName': 'iOS',
  'systemVersion': systemVersion,
  'model': 'iPhone',
  'modelName': 'iPhone 15',
  'localizedModel': 'iPhone',
  'identifierForVendor': 'test-uuid',
  'freeDiskSize': 0,
  'totalDiskSize': 0,
  'isPhysicalDevice': false,
  'physicalRamSize': 0,
  'availableRamSize': 0,
  'isiOSAppOnMac': false,
  'isiOSAppOnVision': false,
  'utsname': {
    'sysname': 'Darwin',
    'nodename': 'test',
    'release': '21.0.0',
    'version': 'test',
    'machine': 'iPhone14,2',
  },
});

Future<void> _initEnvWithIosVersion(
  MockDeviceInfoPlugin mockPlugin, {
  String version = '17.0',
}) async {
  when(mockPlugin.deviceInfo).thenAnswer((_) async => _mockIosDeviceInfo(systemVersion: version));
  await Env.initDeviceInfo(mockPlugin);
}

@GenerateNiceMocks([
  MockSpec<SecureStorageService>(),
  MockSpec<vpn_api.VpnApi>(),
  MockSpec<SubscriptionRepository>(),
  MockSpec<AuthSessionStore>(),
  MockSpec<AnalyticsStore>(),
  MockSpec<RemoteConfigStore>(),
  MockSpec<DeviceInfoPlugin>(),
  MockSpec<SubscriptionConfigStore>(),
])
void main() {
  late SubscriptionStore subscriptionStore;
  late MockVpnApi mockVpnApi;
  late MockSubscriptionRepository mockSubscriptionService;
  late MockAuthSessionStore mockAuthSessionStore;
  late MockAnalyticsStore mockAnalyticsStore;
  late MockRemoteConfigStore mockRemoteConfigStore;
  late MockDeviceInfoPlugin mockDeviceInfoPlugin;
  late MockSubscriptionConfigStore mockConfigStore;

  final subscriptionExpired = Subscription(
    active: false,
    activeUntil: DateTime.now().subtract(const Duration(days: 1)),
    expired: true,
    recurring: false,
  );

  vpn_api.SubscriptionConfigResponse config() => vpn_api.SubscriptionConfigResponse(
    gateways: [],
    plans: [],
    countries: [],
    stripePublishableKey: '',
    stripeReturnUrl: '',
  );

  setUp(() async {
    mockVpnApi = MockVpnApi();
    mockSubscriptionService = MockSubscriptionRepository();
    mockAuthSessionStore = MockAuthSessionStore();
    mockAnalyticsStore = MockAnalyticsStore();
    mockRemoteConfigStore = MockRemoteConfigStore();
    mockDeviceInfoPlugin = MockDeviceInfoPlugin();
    mockConfigStore = MockSubscriptionConfigStore();

    await _initEnvWithIosVersion(mockDeviceInfoPlugin);

    when(mockRemoteConfigStore.hideReedemCode).thenReturn(false);
    when(mockAuthSessionStore.isAuthenticated).thenReturn(false);
    when(mockSubscriptionService.fetchSubscriptionDetails())
        .thenAnswer((_) async => subscriptionExpired);

    // Stub config store with a fulfilled config by default.
    when(mockConfigStore.future).thenAnswer((_) => ObservableFuture.value(config()));
    when(mockConfigStore.ensureLoaded()).thenAnswer((_) async => config());

    subscriptionStore = SubscriptionStore(
      api: mockVpnApi,
      subscriptionService: mockSubscriptionService,
      authSessionStore: mockAuthSessionStore,
      analyticsStore: mockAnalyticsStore,
      remoteConfigStore: mockRemoteConfigStore,
      configStore: mockConfigStore,
    );

    clearInteractions(mockSubscriptionService);
    clearInteractions(mockAuthSessionStore);
    clearInteractions(mockAnalyticsStore);
  });

  group('retryFailedLoad', () {
    test('refetches a subscription whose load failed', () async {
      when(mockAuthSessionStore.isAuthenticated).thenReturn(true);
      when(mockSubscriptionService.fetchSubscriptionDetails())
          .thenAnswer((_) => Future.error(Exception('load failed')));
      final store = SubscriptionStore(
        api: mockVpnApi,
        subscriptionService: mockSubscriptionService,
        authSessionStore: mockAuthSessionStore,
        analyticsStore: mockAnalyticsStore,
        remoteConfigStore: mockRemoteConfigStore,
        configStore: mockConfigStore,
      );
      addTearDown(store.dispose);
      await expectLater(store.subscriptionFuture, throwsException);
      clearInteractions(mockSubscriptionService);

      store.retryFailedLoad();
      await pumpEventQueue();

      verify(mockSubscriptionService.fetchSubscriptionDetails()).called(1);
    });

    SubscriptionStore newStore() {
      final store = SubscriptionStore(
        api: mockVpnApi,
        subscriptionService: mockSubscriptionService,
        authSessionStore: mockAuthSessionStore,
        analyticsStore: mockAnalyticsStore,
        remoteConfigStore: mockRemoteConfigStore,
        configStore: mockConfigStore,
      );
      addTearDown(store.dispose);
      return store;
    }

    test('retries a failed config while the subscription is still loading', () async {
      when(mockAuthSessionStore.isAuthenticated).thenReturn(true);
      when(mockSubscriptionService.fetchSubscriptionDetails())
          .thenAnswer((_) => Completer<Subscription>().future);
      when(mockConfigStore.future)
          .thenAnswer((_) => ObservableFuture.error(Exception('config failed')));
      final store = newStore();
      expect(store.loadStatus, FutureStatus.pending);

      store.retryFailedLoad();
      await pumpEventQueue();

      verify(mockConfigStore.ensureLoaded()).called(1);
    });

    test('retries a failed subscription while the config is still loading', () async {
      when(mockAuthSessionStore.isAuthenticated).thenReturn(true);
      when(mockSubscriptionService.fetchSubscriptionDetails())
          .thenAnswer((_) => Future.error(Exception('load failed')));
      when(mockConfigStore.future).thenAnswer(
        (_) => ObservableFuture(Completer<vpn_api.SubscriptionConfigResponse?>().future),
      );
      final store = newStore();
      await expectLater(store.subscriptionFuture, throwsException);
      expect(store.loadStatus, FutureStatus.pending);
      clearInteractions(mockSubscriptionService);

      store.retryFailedLoad();
      await pumpEventQueue();

      verify(mockSubscriptionService.fetchSubscriptionDetails()).called(1);
    });

    test('leaves a load that succeeded alone', () async {
      subscriptionStore.retryFailedLoad();
      await pumpEventQueue();

      verifyNever(mockSubscriptionService.fetchSubscriptionDetails());
      verifyNever(mockConfigStore.ensureLoaded());
    });
  });

  group('existing-subscriber check', () {
    test('a check that failed with the subscription is asked again once it loads', () async {
      // A first load that fails; a failed refresh would keep the loaded subscription instead.
      when(mockAuthSessionStore.isAuthenticated).thenReturn(true);
      when(mockSubscriptionService.fetchSubscriptionDetails())
          .thenAnswer((_) => Future.error(Exception('load failed')));
      final store = SubscriptionStore(
        api: mockVpnApi,
        subscriptionService: mockSubscriptionService,
        authSessionStore: mockAuthSessionStore,
        analyticsStore: mockAnalyticsStore,
        remoteConfigStore: mockRemoteConfigStore,
        configStore: mockConfigStore,
      );
      addTearDown(store.dispose);

      await expectLater(store.checkForExistingSubscriber(), throwsException);

      when(mockSubscriptionService.fetchSubscriptionDetails())
          .thenAnswer((_) async => Subscription(active: true, planId: 'plan_monthly_basic'));
      await store.refreshSubscription();

      expect(await store.checkForExistingSubscriber(), isNull);
    });

    test('a check that answered is not repeated', () async {
      when(mockAuthSessionStore.isAuthenticated).thenReturn(true);
      when(mockSubscriptionService.fetchSubscriptionDetails())
          .thenAnswer((_) async => Subscription(active: true, planId: 'plan_monthly_basic'));
      await subscriptionStore.refreshSubscription(force: true);

      final first = subscriptionStore.checkForExistingSubscriber();
      await first;

      expect(subscriptionStore.checkForExistingSubscriber(), same(first));
    });
  });

  group('favorite IPs gating', () {
    Future<void> primeWithMetadata(
      vpn_api.SubscriptionConfigResponsePlansInnerMetadata metadata,
    ) async {
      final configWithPlan = vpn_api.SubscriptionConfigResponse(
        gateways: const [],
        plans: [
          vpn_api.SubscriptionConfigResponsePlansInner(
            id: 'plan_fav',
            interval: vpn_api.SubscriptionConfigResponsePlansInnerInterval(
              unit: vpn_api.SubscriptionConfigResponsePlansInnerIntervalUnitEnum.values.firstWhere(
                (u) => u.value == 'month',
              ),
              amount: 1,
            ),
            price: vpn_api.SubscriptionConfigResponsePlansInnerPrice(USD: 0),
            prices: const [],
            supportedGateways: const ['stripe'],
            gatewayInfo: const [],
            metadata: metadata,
          ),
        ],
        countries: const [],
        stripePublishableKey: '',
        stripeReturnUrl: '',
      );
      when(mockConfigStore.future).thenAnswer((_) => ObservableFuture.value(configWithPlan));
      when(mockAuthSessionStore.isAuthenticated).thenReturn(true);
      when(mockSubscriptionService.fetchSubscriptionDetails())
          .thenAnswer((_) async => Subscription(active: true, planId: 'plan_fav'));
      await subscriptionStore.refreshSubscription();
    }

    test('defaults to disallowed with a limit of 5 without plan metadata', () {
      expect(subscriptionStore.favoriteIpsAllowed, isFalse);
      expect(subscriptionStore.favoriteIpsLimit, 5);
    });

    test('reads favorite_ips_allowed and favorite_ips_limit from plan metadata', () async {
      await primeWithMetadata(
        vpn_api.SubscriptionConfigResponsePlansInnerMetadata(
          favoriteIpsAllowed: true,
          favoriteIpsLimit: 10,
        ),
      );

      expect(subscriptionStore.favoriteIpsAllowed, isTrue);
      expect(subscriptionStore.favoriteIpsLimit, 10);
    });

    test('active plan with empty metadata falls back to the defaults', () async {
      await primeWithMetadata(vpn_api.SubscriptionConfigResponsePlansInnerMetadata());

      expect(subscriptionStore.favoriteIpsAllowed, isFalse);
      expect(subscriptionStore.favoriteIpsLimit, 5);
    });
  });

  group('plan location gating', () {
    Future<void> primeWithMetadata(
      vpn_api.SubscriptionConfigResponsePlansInnerMetadata metadata,
    ) async {
      final configWithPlan = vpn_api.SubscriptionConfigResponse(
        gateways: const [],
        plans: [
          vpn_api.SubscriptionConfigResponsePlansInner(
            id: 'plan_loc',
            interval: vpn_api.SubscriptionConfigResponsePlansInnerInterval(
              unit: vpn_api.SubscriptionConfigResponsePlansInnerIntervalUnitEnum.values.firstWhere(
                (u) => u.value == 'month',
              ),
              amount: 1,
            ),
            price: vpn_api.SubscriptionConfigResponsePlansInnerPrice(USD: 0),
            prices: const [],
            supportedGateways: const ['stripe'],
            gatewayInfo: const [],
            metadata: metadata,
          ),
        ],
        countries: const [],
        stripePublishableKey: '',
        stripeReturnUrl: '',
      );
      when(mockConfigStore.future).thenAnswer((_) => ObservableFuture.value(configWithPlan));
      when(mockAuthSessionStore.isAuthenticated).thenReturn(true);
      when(mockSubscriptionService.fetchSubscriptionDetails())
          .thenAnswer((_) async => Subscription(active: true, planId: 'plan_loc'));
      await subscriptionStore.refreshSubscription();
    }

    test('an unresolved plan reports neither capability nor resolution', () {
      // Both flags read false, which is why callers must check hasResolvedPlan
      // rather than treat false as "the plan says no".
      expect(subscriptionStore.hasResolvedPlan, isFalse);
      expect(subscriptionStore.cityLevelAllowed, isFalse);
      expect(subscriptionStore.residentialIPsAllowed, isFalse);
    });

    test('location_targeting_allowed is read from plan metadata', () async {
      await primeWithMetadata(
        vpn_api.SubscriptionConfigResponsePlansInnerMetadata(
          locationTargetingAllowed: true,
          residentialIpsAllowed: true,
        ),
      );

      expect(subscriptionStore.hasResolvedPlan, isTrue);
      expect(subscriptionStore.cityLevelAllowed, isTrue);
      expect(subscriptionStore.residentialIPsAllowed, isTrue);
    });

    test('an explicit false gates city targeting', () async {
      await primeWithMetadata(
        vpn_api.SubscriptionConfigResponsePlansInnerMetadata(
          locationTargetingAllowed: false,
          residentialIpsAllowed: false,
        ),
      );

      expect(subscriptionStore.hasResolvedPlan, isTrue);
      expect(subscriptionStore.cityLevelAllowed, isFalse);
      expect(subscriptionStore.residentialIPsAllowed, isFalse);
    });

    test('a resolved plan with empty metadata gates both, like favorite IPs', () async {
      await primeWithMetadata(vpn_api.SubscriptionConfigResponsePlansInnerMetadata());

      expect(subscriptionStore.hasResolvedPlan, isTrue);
      expect(subscriptionStore.cityLevelAllowed, isFalse);
      expect(subscriptionStore.residentialIPsAllowed, isFalse);
    });
  });

  // The account-settings widget tests stub billingPeriodMonths, so only these
  // exercise the lookup that supplies the tooltip's billing claim.
  group('billingPeriodMonths', () {
    Future<void> primeWithInterval({
      required String planId,
      required String subscriptionPlanId,
      required String unit,
      required num amount,
      bool active = true,
    }) async {
      final configWithPlan = vpn_api.SubscriptionConfigResponse(
        gateways: const [],
        plans: [
          vpn_api.SubscriptionConfigResponsePlansInner(
            id: planId,
            interval: vpn_api.SubscriptionConfigResponsePlansInnerInterval(
              unit: vpn_api.SubscriptionConfigResponsePlansInnerIntervalUnitEnum.values.firstWhere(
                (u) => u.value == unit,
              ),
              amount: amount,
            ),
            price: vpn_api.SubscriptionConfigResponsePlansInnerPrice(USD: 0),
            prices: const [],
            supportedGateways: const ['stripe'],
            gatewayInfo: const [],
            metadata: vpn_api.SubscriptionConfigResponsePlansInnerMetadata(),
          ),
        ],
        countries: const [],
        stripePublishableKey: '',
        stripeReturnUrl: '',
      );
      when(mockConfigStore.future).thenAnswer((_) => ObservableFuture.value(configWithPlan));
      when(mockAuthSessionStore.isAuthenticated).thenReturn(true);
      when(mockSubscriptionService.fetchSubscriptionDetails())
          .thenAnswer((_) async => Subscription(active: active, planId: subscriptionPlanId));
      await subscriptionStore.refreshSubscription();
    }

    // The plan id is not the source of truth; the configured interval is.
    test('prefers the configured interval over what the plan id reads like', () async {
      await primeWithInterval(
        planId: 'plan_yearly_pro',
        subscriptionPlanId: 'plan_yearly_pro',
        unit: 'month',
        amount: 6,
      );

      expect(subscriptionStore.billingPeriodMonths, 6);
    });

    test('converts a year interval into months', () async {
      await primeWithInterval(
        planId: 'plan_2_years',
        subscriptionPlanId: 'plan_2_years',
        unit: 'year',
        amount: 2,
      );

      expect(subscriptionStore.billingPeriodMonths, 24);
    });

    test('reads a month interval as given', () async {
      await primeWithInterval(
        planId: 'plan_monthly',
        subscriptionPlanId: 'plan_monthly',
        unit: 'month',
        amount: 1,
      );

      expect(subscriptionStore.billingPeriodMonths, 1);
    });

    test('is null when the config has no plan matching the subscription', () async {
      await primeWithInterval(
        planId: 'plan_other',
        subscriptionPlanId: 'plan_missing',
        unit: 'year',
        amount: 1,
      );

      expect(subscriptionStore.billingPeriodMonths, isNull);
    });

    test('is null for an inactive subscription', () async {
      await primeWithInterval(
        planId: 'plan_monthly',
        subscriptionPlanId: 'plan_monthly',
        unit: 'month',
        amount: 1,
        active: false,
      );

      expect(subscriptionStore.billingPeriodMonths, isNull);
    });

    test('is null before the config resolves', () {
      expect(subscriptionStore.billingPeriodMonths, isNull);
    });
  });

  group('extensionOffer', () {
    vpn_api.SubscriptionConfigResponsePlansInnerMetadataExtension extension({
      int days = 7,
      String price = '4.62',
    }) => vpn_api.SubscriptionConfigResponsePlansInnerMetadataExtension(
      duration: vpn_api.SubscriptionConfigResponsePlansInnerMetadataExtensionDuration(
        unit: vpn_api.SubscriptionConfigResponsePlansInnerMetadataExtensionDurationUnitEnum.day,
        amount: days,
      ),
      price: price,
    );

    vpn_api.SubscriptionConfigResponsePlansInnerPricesInner price(String currency) =>
        vpn_api.SubscriptionConfigResponsePlansInnerPricesInner(
          currency: currency,
          discountAmount: '',
          discountUnits: '',
          discountedFullPrice: '18.49',
          discountedMonthlyPrice: '18.49',
          fullPrice: '18.49',
          monthlyPrice: '18.49',
        );

    final monthly = Subscription(
      active: true,
      recurring: true,
      gateway: 'primer',
      planId: 'plan_monthly_pro',
      extensionEligible: true,
    );

    Future<void> prime({
      required Subscription subscription,
      vpn_api.SubscriptionConfigResponsePlansInnerMetadataExtension? planExtension,
      List<String> currencies = const ['USD'],
    }) async {
      final configWithPlan = vpn_api.SubscriptionConfigResponse(
        gateways: const [],
        plans: [
          vpn_api.SubscriptionConfigResponsePlansInner(
            id: 'plan_monthly_pro',
            interval: vpn_api.SubscriptionConfigResponsePlansInnerInterval(
              unit: vpn_api.SubscriptionConfigResponsePlansInnerIntervalUnitEnum.month,
              amount: 1,
            ),
            price: vpn_api.SubscriptionConfigResponsePlansInnerPrice(USD: 18.49),
            prices: currencies.map(price).toList(),
            supportedGateways: const ['primer'],
            gatewayInfo: const [],
            metadata: vpn_api.SubscriptionConfigResponsePlansInnerMetadata(
              extension_: planExtension,
            ),
          ),
        ],
        countries: const [],
        stripePublishableKey: '',
        stripeReturnUrl: '',
      );
      when(mockConfigStore.future).thenAnswer((_) => ObservableFuture.value(configWithPlan));
      when(mockAuthSessionStore.isAuthenticated).thenReturn(true);
      when(mockSubscriptionService.fetchSubscriptionDetails())
          .thenAnswer((_) async => subscription);
      await subscriptionStore.refreshSubscription();
    }

    test('offers what the plan states to an eligible subscriber', () async {
      await prime(subscription: monthly, planExtension: extension());

      expect(
        subscriptionStore.extensionOffer,
        SubscriptionExtensionOffer(days: 7, price: '4.62', currency: 'USD'),
      );
    });

    test('is null when the backend says the subscriber is not eligible', () async {
      await prime(
        subscription: monthly.copyWith(extensionEligible: false),
        planExtension: extension(),
      );

      expect(subscriptionStore.extensionOffer, isNull);
    });

    test('is null when the subscription carries no eligibility', () async {
      await prime(
        subscription: monthly.copyWith(extensionEligible: null),
        planExtension: extension(),
      );

      expect(subscriptionStore.extensionOffer, isNull);
    });

    // The flag alone decides: no renewal, pause or gateway rule of the app's own.
    for (final (name, subscription) in [
      ('auto-renewal off', monthly.copyWith(recurring: false)),
      ('paused', monthly.copyWith(paused: true)),
      ('billed by apple', monthly.copyWith(gateway: 'apple')),
      ('no gateway', monthly.copyWith(gateway: null)),
    ]) {
      test('offers it to an eligible subscriber with $name', () async {
        await prime(subscription: subscription, planExtension: extension());

        expect(subscriptionStore.extensionOffer, isNotNull);
      });
    }

    test('reads the currency from the plan', () async {
      await prime(subscription: monthly, planExtension: extension(), currencies: ['EUR']);

      expect(subscriptionStore.extensionOffer?.currency, 'EUR');
    });

    test('assumes dollars when the plan lists no price', () async {
      await prime(subscription: monthly, planExtension: extension(), currencies: []);

      expect(subscriptionStore.extensionOffer?.currency, 'USD');
    });

    test('is null when the plan has no extension', () async {
      await prime(subscription: monthly);

      expect(subscriptionStore.extensionOffer, isNull);
    });

    test('is null when the subscription is on another plan', () async {
      await prime(
        subscription: monthly.copyWith(planId: 'plan_yearly_pro'),
        planExtension: extension(),
      );

      expect(subscriptionStore.extensionOffer, isNull);
    });

    test('is null for an inactive subscription', () async {
      await prime(subscription: monthly.copyWith(active: false), planExtension: extension());

      expect(subscriptionStore.extensionOffer, isNull);
    });

    test('is null for an extension that adds no days', () async {
      await prime(subscription: monthly, planExtension: extension(days: 0));

      expect(subscriptionStore.extensionOffer, isNull);
    });

    test('is null for an extension without a price', () async {
      await prime(
        subscription: monthly,
        planExtension: extension(price: ''),
      );

      expect(subscriptionStore.extensionOffer, isNull);
    });

    // What happens on return from checkout: the forced refresh flips the flag.
    test('withdraws the offer when a refresh reports the subscriber no longer eligible', () async {
      await prime(subscription: monthly, planExtension: extension());
      final seen = <SubscriptionExtensionOffer?>[];
      addTearDown(reaction((_) => subscriptionStore.extensionOffer, seen.add).call);

      when(mockSubscriptionService.fetchSubscriptionDetails())
          .thenAnswer((_) async => monthly.copyWith(extensionEligible: false));
      await subscriptionStore.refreshSubscription(force: true);
      await pumpEventQueue();

      expect(seen, [null]);
    });

    test('is null for an eligible subscriber while the config is still loading', () async {
      when(mockConfigStore.future).thenAnswer(
        (_) => ObservableFuture(Completer<vpn_api.SubscriptionConfigResponse?>().future),
      );
      when(mockAuthSessionStore.isAuthenticated).thenReturn(true);
      when(mockSubscriptionService.fetchSubscriptionDetails()).thenAnswer((_) async => monthly);
      await subscriptionStore.refreshSubscription();

      expect(subscriptionStore.isSubscribed, isTrue);
      expect(subscriptionStore.extensionOffer, isNull);
    });
  });

  test('createExtension returns the id the service hands back', () async {
    when(mockSubscriptionService.createExtension()).thenAnswer((_) async => 'ext-1');

    expect(await subscriptionStore.createExtension(), 'ext-1');
  });

  group('SubscriptionStore', () {
    test('fetches subscription config successfully', () async {
      when(mockConfigStore.ensureLoaded()).thenAnswer((_) async => config());
      when(mockConfigStore.future).thenAnswer((_) => ObservableFuture.value(config()));

      await subscriptionStore.ensureSubscriptionConfigLoaded();

      expect(subscriptionStore.storeState, StoreState.available);
      verify(mockConfigStore.ensureLoaded()).called(1);
    });

    test('handles subscription config fetch failure (NotAvailableException)', () async {
      when(mockConfigStore.ensureLoaded()).thenAnswer((_) async => null);
      when(mockConfigStore.future).thenAnswer((_) => ObservableFuture.value(null));

      await subscriptionStore.ensureSubscriptionConfigLoaded();

      expect(subscriptionStore.storeState, StoreState.notAvailable);
      verify(mockConfigStore.ensureLoaded()).called(1);
    });

    test('refreshSubscription triggers fetch when last value is inactive', () async {
      when(mockAuthSessionStore.isAuthenticated).thenReturn(true);

      // First refresh returns inactive, second returns active.
      final inactive = Subscription(
        active: false,
        activeUntil: DateTime.now().subtract(const Duration(days: 1)),
        expired: true,
        recurring: false,
      );
      final active = Subscription(
        active: true,
        activeUntil: DateTime.now().add(const Duration(days: 30)),
        expired: false,
        recurring: true,
      );

      when(mockSubscriptionService.fetchSubscriptionDetails()).thenAnswer((_) async => inactive);
      await subscriptionStore.refreshSubscription();
      expect(subscriptionStore.isSubscribed, false);

      when(mockSubscriptionService.fetchSubscriptionDetails()).thenAnswer((_) async => active);
      await subscriptionStore.refreshSubscription();

      expect(subscriptionStore.isSubscribed, true);
      verify(mockSubscriptionService.fetchSubscriptionDetails()).called(2);
    });

    test('refreshSubscription does not refetch when already active and not rejected', () async {
      when(mockAuthSessionStore.isAuthenticated).thenReturn(true);

      final active = Subscription(
        active: true,
        activeUntil: DateTime.now().add(const Duration(days: 30)),
        expired: false,
        recurring: true,
      );

      when(mockSubscriptionService.fetchSubscriptionDetails()).thenAnswer((_) async => active);

      await subscriptionStore.refreshSubscription();
      expect(subscriptionStore.isSubscribed, true);

      await subscriptionStore.refreshSubscription();
      expect(subscriptionStore.isSubscribed, true);

      // Only the initial call should happen; second refresh should not refetch.
      verify(mockSubscriptionService.fetchSubscriptionDetails()).called(1);
    });

    test('mockSubscriptionFailureStatus makes refreshSubscription refetch', () async {
      when(mockAuthSessionStore.isAuthenticated).thenReturn(true);

      subscriptionStore.mockSubscriptionFailureStatus();

      final active = Subscription(
        active: true,
        activeUntil: DateTime.now().add(const Duration(days: 30)),
        expired: false,
        recurring: true,
      );
      when(mockSubscriptionService.fetchSubscriptionDetails()).thenAnswer((_) async => active);

      await subscriptionStore.refreshSubscription();

      expect(subscriptionStore.isSubscribed, true);
      verify(mockSubscriptionService.fetchSubscriptionDetails()).called(1);
    });

    group('a failed refresh', () {
      final active = Subscription(
        active: true,
        activeUntil: DateTime.now().add(const Duration(days: 30)),
        expired: false,
        recurring: true,
        planId: 'pro',
      );

      void failFetch() =>
          when(mockSubscriptionService.fetchSubscriptionDetails())
              .thenAnswer((_) => Future.error(Exception('offline')));

      setUp(() async {
        when(mockAuthSessionStore.isAuthenticated).thenReturn(true);
        when(mockSubscriptionService.fetchSubscriptionDetails()).thenAnswer((_) async => active);
        await subscriptionStore.refreshSubscription();
      });

      test('keeps the loaded subscription and still reaches the caller', () async {
        failFetch();

        await expectLater(subscriptionStore.refreshSubscription(force: true), throwsException);

        expect(subscriptionStore.subscriptionFuture.status, FutureStatus.fulfilled);
        expect(subscriptionStore.subscriptionFuture.value, active);
        expect(subscriptionStore.isSubscribed, true);
      });

      test('is replaced by the next successful refresh', () async {
        failFetch();
        await expectLater(subscriptionStore.refreshSubscription(force: true), throwsException);

        final paused = Subscription(active: true, paused: true, planId: 'pro');
        when(mockSubscriptionService.fetchSubscriptionDetails()).thenAnswer((_) async => paused);
        await subscriptionStore.refreshSubscription(force: true);

        expect(subscriptionStore.subscriptionFuture.value, paused);
      });

      test('with nothing loaded leaves the store rejected', () async {
        subscriptionStore.mockSubscriptionFailureStatus();
        failFetch();

        await expectLater(subscriptionStore.refreshSubscription(), throwsException);

        expect(subscriptionStore.subscriptionFuture.status, FutureStatus.rejected);
      });

      test('after a pause does not keep the now outdated subscription', () async {
        failFetch();

        await expectLater(subscriptionStore.pauseSubscription('3'), throwsException);

        expect(subscriptionStore.subscriptionFuture.status, FutureStatus.rejected);
      });

      test('after a resume does not keep the now outdated subscription', () async {
        failFetch();

        await expectLater(subscriptionStore.resumeSubscription(), throwsException);

        expect(subscriptionStore.subscriptionFuture.status, FutureStatus.rejected);
      });

      test('a failed updateSubscription keeps the loaded subscription', () async {
        await expectLater(
          subscriptionStore.updateSubscription(() => Future.error(Exception('not verified'))),
          throwsException,
        );

        expect(subscriptionStore.subscriptionFuture.status, FutureStatus.fulfilled);
        expect(subscriptionStore.subscriptionFuture.value, active);
      });
    });

    group('loadStatus', () {
      void stubConfig(ObservableFuture<vpn_api.SubscriptionConfigResponse?> future) =>
          when(mockConfigStore.future).thenAnswer((_) => future);

      test('is fulfilled once the subscription and the config have loaded', () {
        expect(subscriptionStore.loadStatus, FutureStatus.fulfilled);
      });

      test('is rejected when the config failed', () {
        stubConfig(ObservableFuture.error(Exception('offline')));

        expect(subscriptionStore.loadStatus, FutureStatus.rejected);
      });

      test('is pending while the config loads', () {
        stubConfig(ObservableFuture(Completer<vpn_api.SubscriptionConfigResponse?>().future));

        expect(subscriptionStore.loadStatus, FutureStatus.pending);
      });

      test('is rejected when the subscription failed', () {
        subscriptionStore.mockSubscriptionFailureStatus();

        expect(subscriptionStore.loadStatus, FutureStatus.rejected);
      });

      test('stays pending until both have settled', () {
        subscriptionStore.mockSubscriptionFailureStatus();
        stubConfig(ObservableFuture(Completer<vpn_api.SubscriptionConfigResponse?>().future));

        expect(subscriptionStore.loadStatus, FutureStatus.pending);
      });
    });

    test(
      'refreshSubscription sets analytics user properties for planId, validTo, userStatus, gateway',
      () async {
        when(mockAuthSessionStore.isAuthenticated).thenReturn(true);

        final paid = Subscription(
          active: true,
          activeUntil: DateTime.now().add(const Duration(days: 7)),
          expired: false,
          recurring: true,
          planId: 'plan_123',
          gateway: 'Stripe',
        );
        when(mockSubscriptionService.fetchSubscriptionDetails()).thenAnswer((_) async => paid);

        await subscriptionStore.refreshSubscription();

        final captured = verify(mockAnalyticsStore.setUserProperty(captureAny)).captured
            .cast<AnalyticsUserProperty>();
        // planId, validTo, userStatus, gateway.
        expect(captured.length, 4);
        final gatewayProp = captured.firstWhere(
          (p) => p.rawName == AnalyticsUserPropName.gateway.formattedName,
        );
        // Gateway is normalised to lower-case.
        expect(gatewayProp.value, 'stripe');
      },
    );

    group('canRedeemCode', () {
      test('returns false when hideReedemCode remote config is true', () async {
        subscriptionStore.testIsIOS = true;
        when(mockRemoteConfigStore.hideReedemCode).thenReturn(true);

        expect(subscriptionStore.canRedeemCode, isFalse);
      });

      test('returns false on non-iOS platform', () async {
        when(mockAuthSessionStore.isAuthenticated).thenReturn(true);
        when(mockSubscriptionService.fetchSubscriptionDetails())
            .thenAnswer((_) async => Subscription.empty());

        await subscriptionStore.refreshSubscription();

        expect(subscriptionStore.canRedeemCode, isFalse);
      });

      test('returns true when no active subscription on iOS', () async {
        subscriptionStore.testIsIOS = true;
        when(mockAuthSessionStore.isAuthenticated).thenReturn(true);
        when(mockSubscriptionService.fetchSubscriptionDetails())
            .thenAnswer((_) async => Subscription.empty());

        await subscriptionStore.refreshSubscription();

        expect(subscriptionStore.canRedeemCode, isTrue);
      });

      test('returns true when active subscription with apple gateway on iOS', () async {
        subscriptionStore.testIsIOS = true;
        when(mockAuthSessionStore.isAuthenticated).thenReturn(true);
        when(mockSubscriptionService.fetchSubscriptionDetails()).thenAnswer(
          (_) async => Subscription(
            active: true,
            activeUntil: DateTime.now().add(const Duration(days: 30)),
            expired: false,
            recurring: true,
            gateway: 'apple',
          ),
        );

        await subscriptionStore.refreshSubscription();

        expect(subscriptionStore.canRedeemCode, isTrue);
      });

      test('returns false when active subscription with non-apple gateway on iOS', () async {
        subscriptionStore.testIsIOS = true;
        when(mockAuthSessionStore.isAuthenticated).thenReturn(true);
        when(mockSubscriptionService.fetchSubscriptionDetails()).thenAnswer(
          (_) async => Subscription(
            active: true,
            activeUntil: DateTime.now().add(const Duration(days: 30)),
            expired: false,
            recurring: true,
            gateway: 'stripe',
          ),
        );

        await subscriptionStore.refreshSubscription();

        expect(subscriptionStore.canRedeemCode, isFalse);
      });

      test('returns false when active subscription with null gateway on iOS', () async {
        subscriptionStore.testIsIOS = true;
        when(mockAuthSessionStore.isAuthenticated).thenReturn(true);
        when(mockSubscriptionService.fetchSubscriptionDetails()).thenAnswer(
          (_) async => Subscription(
            active: true,
            activeUntil: DateTime.now().add(const Duration(days: 30)),
            expired: false,
            recurring: true,
          ),
        );

        await subscriptionStore.refreshSubscription();

        expect(subscriptionStore.canRedeemCode, isFalse);
      });

      test('returns false when iOS version is below 14', () async {
        await _initEnvWithIosVersion(mockDeviceInfoPlugin, version: '13.7');
        subscriptionStore.testIsIOS = true;

        expect(subscriptionStore.canRedeemCode, isFalse);
      });

      test('returns true when iOS version is exactly 14', () async {
        await _initEnvWithIosVersion(mockDeviceInfoPlugin, version: '14.0');
        subscriptionStore.testIsIOS = true;
        when(mockAuthSessionStore.isAuthenticated).thenReturn(true);
        when(mockSubscriptionService.fetchSubscriptionDetails())
            .thenAnswer((_) async => Subscription.empty());

        await subscriptionStore.refreshSubscription();

        expect(subscriptionStore.canRedeemCode, isTrue);
      });

      test('returns true when iOS version is above 14', () async {
        await _initEnvWithIosVersion(mockDeviceInfoPlugin, version: '18.3.1');
        subscriptionStore.testIsIOS = true;
        when(mockAuthSessionStore.isAuthenticated).thenReturn(true);
        when(mockSubscriptionService.fetchSubscriptionDetails())
            .thenAnswer((_) async => Subscription.empty());

        await subscriptionStore.refreshSubscription();

        expect(subscriptionStore.canRedeemCode, isTrue);
      });

      test('returns false when deviceInfo is not IosDeviceInfo', () async {
        when(mockDeviceInfoPlugin.deviceInfo).thenAnswer((_) async => BaseDeviceInfo({}));
        await Env.initDeviceInfo(mockDeviceInfoPlugin);
        subscriptionStore.testIsIOS = true;

        expect(subscriptionStore.canRedeemCode, isFalse);
      });
    });

    group('useWebFlow', () {
      Future<void> primeSubscription(Subscription subscription) async {
        when(mockAuthSessionStore.isAuthenticated).thenReturn(true);
        when(mockSubscriptionService.fetchSubscriptionDetails())
            .thenAnswer((_) async => subscription);
        await subscriptionStore.refreshSubscription();
      }

      test('returns true on Windows with no active subscription (first-time buyer)', () async {
        subscriptionStore.testIsWindows = true;
        expect(subscriptionStore.useWebFlow, isTrue);
      });

      test('returns false for active store sub on Windows (managed in store, not web)', () async {
        subscriptionStore.testIsWindows = true;
        await primeSubscription(
          Subscription(active: true, gateway: 'apple', planId: 'plan_yearly_plus'),
        );
        expect(subscriptionStore.useWebFlow, isFalse);
      });

      test('returns true for active web (stripe) sub on Windows', () async {
        subscriptionStore.testIsWindows = true;
        await primeSubscription(
          Subscription(active: true, gateway: 'stripe', planId: 'plan_yearly_pro'),
        );
        expect(subscriptionStore.useWebFlow, isTrue);
      });

      test('returns false when subscription is inactive', () async {
        await primeSubscription(Subscription.empty());
        expect(subscriptionStore.useWebFlow, isFalse);
      });

      test('returns false for active apple sub (any platform)', () async {
        await primeSubscription(
          Subscription(active: true, gateway: 'apple', planId: 'plan_yearly_plus'),
        );
        expect(subscriptionStore.useWebFlow, isFalse);
      });

      test('returns false for active google sub (any platform)', () async {
        await primeSubscription(
          Subscription(active: true, gateway: 'google', planId: 'plan_yearly_plus'),
        );
        expect(subscriptionStore.useWebFlow, isFalse);
      });

      test('returns true for active stripe sub (credit card -> web)', () async {
        await primeSubscription(
          Subscription(active: true, gateway: 'stripe', planId: 'plan_yearly_pro'),
        );
        expect(subscriptionStore.useWebFlow, isTrue);
      });

      test('returns true for active adyen sub (credit card -> web)', () async {
        await primeSubscription(
          Subscription(active: true, gateway: 'adyen', planId: 'plan_yearly_pro'),
        );
        expect(subscriptionStore.useWebFlow, isTrue);
      });

      test('returns true for active paypal sub', () async {
        await primeSubscription(
          Subscription(active: true, gateway: 'paypal', planId: 'plan_yearly_pro'),
        );
        expect(subscriptionStore.useWebFlow, isTrue);
      });

      test('returns true for active coingate sub', () async {
        await primeSubscription(
          Subscription(active: true, gateway: 'coingate', planId: 'plan_yearly_pro'),
        );
        expect(subscriptionStore.useWebFlow, isTrue);
      });
    });

    group('isStoreSubOnForeignPlatform', () {
      Future<void> primeSubscription(Subscription subscription) async {
        when(mockAuthSessionStore.isAuthenticated).thenReturn(true);
        when(mockSubscriptionService.fetchSubscriptionDetails())
            .thenAnswer((_) async => subscription);
        await subscriptionStore.refreshSubscription();
      }

      test('returns false when subscription is inactive', () async {
        subscriptionStore.testIsWindows = true;
        await primeSubscription(Subscription.empty());
        expect(subscriptionStore.isStoreSubOnForeignPlatform, isFalse);
      });

      test('returns false for active web (stripe) sub on any platform', () async {
        subscriptionStore.testIsWindows = true;
        await primeSubscription(
          Subscription(active: true, gateway: 'stripe', planId: 'plan_yearly_pro'),
        );
        expect(subscriptionStore.isStoreSubOnForeignPlatform, isFalse);
      });

      test('returns true for apple sub on Windows', () async {
        subscriptionStore.testIsWindows = true;
        await primeSubscription(
          Subscription(active: true, gateway: 'apple', planId: 'plan_yearly_plus'),
        );
        expect(subscriptionStore.isStoreSubOnForeignPlatform, isTrue);
      });

      test('returns true for apple sub on Android', () async {
        subscriptionStore.testIsAndroid = true;
        await primeSubscription(
          Subscription(active: true, gateway: 'apple', planId: 'plan_yearly_plus'),
        );
        expect(subscriptionStore.isStoreSubOnForeignPlatform, isTrue);
      });

      test('returns false for apple sub on iOS (matching store)', () async {
        subscriptionStore.testIsIOS = true;
        await primeSubscription(
          Subscription(active: true, gateway: 'apple', planId: 'plan_yearly_plus'),
        );
        expect(subscriptionStore.isStoreSubOnForeignPlatform, isFalse);
      });

      test('returns false for apple sub on macOS (matching store)', () async {
        subscriptionStore.testIsMacOS = true;
        await primeSubscription(
          Subscription(active: true, gateway: 'apple', planId: 'plan_yearly_plus'),
        );
        expect(subscriptionStore.isStoreSubOnForeignPlatform, isFalse);
      });

      test('returns true for google sub on Windows', () async {
        subscriptionStore.testIsWindows = true;
        await primeSubscription(
          Subscription(active: true, gateway: 'google', planId: 'plan_yearly_plus'),
        );
        expect(subscriptionStore.isStoreSubOnForeignPlatform, isTrue);
      });

      test('returns true for google sub on iOS', () async {
        subscriptionStore.testIsIOS = true;
        await primeSubscription(
          Subscription(active: true, gateway: 'google', planId: 'plan_yearly_plus'),
        );
        expect(subscriptionStore.isStoreSubOnForeignPlatform, isTrue);
      });

      test('returns false for google sub on Android (matching store)', () async {
        subscriptionStore.testIsAndroid = true;
        await primeSubscription(
          Subscription(active: true, gateway: 'google', planId: 'plan_yearly_plus'),
        );
        expect(subscriptionStore.isStoreSubOnForeignPlatform, isFalse);
      });
    });

    group('isOnMaxPlan', () {
      late vpn_api.SubscriptionConfigResponse configWithPlans;

      vpn_api.SubscriptionConfigResponsePlansInner plan({
        required String id,
        required List<String> supportedGateways,
        String intervalUnit = 'month',
        int intervalAmount = 1,
      }) => vpn_api.SubscriptionConfigResponsePlansInner(
        id: id,
        interval: vpn_api.SubscriptionConfigResponsePlansInnerInterval(
          unit: vpn_api.SubscriptionConfigResponsePlansInnerIntervalUnitEnum.values.firstWhere(
            (u) => u.value == intervalUnit,
          ),
          amount: intervalAmount,
        ),
        price: vpn_api.SubscriptionConfigResponsePlansInnerPrice(USD: 0),
        prices: const [],
        supportedGateways: supportedGateways,
        gatewayInfo: const [],
        metadata: vpn_api.SubscriptionConfigResponsePlansInnerMetadata(),
      );

      setUp(() {
        configWithPlans = vpn_api.SubscriptionConfigResponse(
          gateways: const [],
          plans: [
            plan(id: 'plan_yearly_plus', supportedGateways: ['google'], intervalUnit: 'year'),
            plan(
              id: 'plan_2_years_pro',
              supportedGateways: ['stripe', 'primer'],
              intervalUnit: 'year',
              intervalAmount: 2,
            ),
            plan(
              id: 'plan_yearly_pro',
              supportedGateways: ['stripe', 'primer'],
              intervalUnit: 'year',
            ),
          ],
          countries: const [],
          stripePublishableKey: '',
          stripeReturnUrl: '',
        );
        when(mockConfigStore.future).thenAnswer((_) => ObservableFuture.value(configWithPlans));
        // Production planFeatures only lists the in-app sellable tiers (Basic,
        // Plus); Pro is web-only and absent. The intrinsic tier order must
        // still rank the 2-year Pro plan as the max.
        when(mockRemoteConfigStore.planFeatures).thenReturn([
          SubscriptionPlanFeatures(
            name: 'Basic',
            planIds: {'plan_monthly_basic', 'plan_yearly_basic'},
            previewFeatures: const {},
            detailedFeatures: const {},
          ),
          SubscriptionPlanFeatures(
            name: 'Plus',
            planIds: {'plan_monthly_plus', 'plan_yearly_plus'},
            previewFeatures: const {},
            detailedFeatures: const {},
          ),
        ]);
      });

      Future<void> primeSubscription(Subscription subscription) async {
        when(mockAuthSessionStore.isAuthenticated).thenReturn(true);
        when(mockSubscriptionService.fetchSubscriptionDetails())
            .thenAnswer((_) async => subscription);
        await subscriptionStore.refreshSubscription();
        await subscriptionStore.ensureSubscriptionConfigLoaded();
      }

      test('returns false when subscription is inactive', () async {
        await primeSubscription(Subscription.empty());
        expect(subscriptionStore.isOnMaxPlan, isFalse);
      });

      test('returns true when google sub is on yearly Plus (mobile max)', () async {
        await primeSubscription(
          Subscription(active: true, gateway: 'google', planId: 'plan_yearly_plus'),
        );
        expect(subscriptionStore.isOnMaxPlan, isTrue);
      });

      test('returns true when stripe sub is on 2-year Pro (web max)', () async {
        await primeSubscription(
          Subscription(active: true, gateway: 'stripe', planId: 'plan_2_years_pro'),
        );
        expect(subscriptionStore.isOnMaxPlan, isTrue);
      });

      test('returns false when stripe sub is on yearly Pro (1-year < 2-year)', () async {
        await primeSubscription(
          Subscription(active: true, gateway: 'stripe', planId: 'plan_yearly_pro'),
        );
        expect(subscriptionStore.isOnMaxPlan, isFalse);
      });

      test('returns true for primer sub on 2-year Pro (web max, like any web gateway)', () async {
        // Primer is a normal web gateway in supportedGateways; the 2-year Pro
        // plan ranks as the max via the intrinsic tier order, even though
        // planFeatures has no Pro tier.
        await primeSubscription(
          Subscription(active: true, gateway: 'primer', planId: 'plan_2_years_pro'),
        );
        expect(subscriptionStore.isOnMaxPlan, isTrue);
      });

      test('returns false for primer sub on a lower plan (upgrade still possible)', () async {
        await primeSubscription(
          Subscription(active: true, gateway: 'primer', planId: 'plan_yearly_pro'),
        );
        expect(subscriptionStore.isOnMaxPlan, isFalse);
      });

      test('returns false when config is missing', () async {
        when(mockConfigStore.future).thenAnswer((_) => ObservableFuture.value(null));
        when(mockConfigStore.ensureLoaded()).thenAnswer((_) async => null);
        await primeSubscription(
          Subscription(active: true, gateway: 'google', planId: 'plan_yearly_plus'),
        );
        expect(subscriptionStore.isOnMaxPlan, isFalse);
      });
    });
  });
}
