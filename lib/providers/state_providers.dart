//state providers

import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mysterium_vpn/common/utils/utils.dart';
import 'package:mysterium_vpn/env.dart';
import 'package:mysterium_vpn/providers/connect_haptic.dart';
import 'package:mysterium_vpn/providers/repository_providers.dart';
import 'package:mysterium_vpn/providers/service_providers.dart';
import 'package:mysterium_vpn/services/services.dart';
import 'package:mysterium_vpn/stores/remote_config/config_cat_user_store.dart';
import 'package:mysterium_vpn/stores/smart_refresh_store.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:mysterium_vpn/stores/subscription_cancellation_store.dart';
import 'package:mysterium_vpn/stores/subscription_config_store.dart';
import 'package:mysterium_vpn/stores/subscription_plans_store.dart';
import 'package:mysterium_vpn/stores/subscription_purchase_store.dart';

final localeStorePOD = Provider<LocaleStore>(
  (ref) => LocaleStore(settings: ref.watch(appSettingsRepositoryPOD)),
);

final authSessionStorePOD = Provider<AuthSessionStore>((ref) {
  final store = AuthSessionStore(
    repository: ref.watch(sessionRepositoryPOD),
    remoteConfigStore: ref.watch(remoteConfigStorePOD),
  );

  ref.onDispose(store.dispose);

  return store;
});

final authStorePOD = Provider<AuthStore>((ref) {
  final authService = ref.watch(authServicePOD);
  final authSessionStore = ref.watch(authSessionStorePOD);
  final appLinks = ref.watch(appLinksPOD);
  final analyticsStore = ref.watch(analyticsStorePOD);
  final logger = ref.watch(loggerPOD);
  final abTestingStore = ref.watch(abTestingStorePOD);
  final deviceIDStore = ref.watch(deviceIDStorePOD);

  return AuthStore(
    flow: ref.watch(authFlowRepositoryPOD),
    session: ref.watch(sessionRepositoryPOD),
    authService: authService,
    authSessionStore: authSessionStore,
    appLinks: appLinks,
    analyticsStore: analyticsStore,
    logger: logger,
    abTestingStore: abTestingStore,
    deviceIDStore: deviceIDStore,
  );
});

final mqttConnectionStorePOD = Provider<MqttConnectionStore>((ref) {
  final store = MqttConnectionStore(
    mqtt: ref.watch(vpnApiMQTTPOD),
    analytics: ref.watch(analyticsStorePOD),
    logger: ref.watch(loggerPOD),
  );
  ref.onDispose(store.dispose);

  return store;
});

final mqttStorePOD = Provider<MqttStore>((ref) {
  final mqttService = ref.watch(vpnApiMQTTPOD);
  final logger = ref.watch(loggerPOD);

  final store = MqttStore(mqtt: mqttService, logger: logger);
  ref.onDispose(store.dispose);

  return store;
});

final themeStorePOD = Provider<ThemeStore>(
  (ref) => ThemeStore(settings: ref.watch(appSettingsRepositoryPOD)),
);

final hapticsStorePOD = Provider<HapticsStore>(
  (ref) => HapticsStore(settings: ref.watch(appSettingsRepositoryPOD)),
);

final homeTabsStorePOD = Provider<HomeTabsStore>((ref) {
  final store = HomeTabsStore(
    ref.watch(authSessionStorePOD),
    analyticsStore: ref.watch(analyticsStorePOD),
    subscriptionStore: ref.watch(subscriptionStorePOD),
    locationsQueryStore: ref.watch(locationsQueryStorePOD),
  );
  ref.onDispose(store.dispose);
  return store;
});

final vpnStorePOD = Provider<VpnStore>((ref) {
  final externalApiService = ref.watch(externalApiServicePOD);
  final mqttService = ref.watch(vpnApiMQTTPOD);
  final locationsStore = ref.watch(locationsStorePOD);
  final subscriptionStore = ref.watch(subscriptionStorePOD);
  final logger = ref.watch(loggerPOD);
  final analyticsStore = ref.watch(analyticsStorePOD);
  final authSessionStore = ref.watch(authSessionStorePOD);
  final realIPInfoStore = ref.watch(realIPInfoStorePOD);
  final dnsStore = ref.watch(dnsStorePOD);
  final refreshIPStore = ref.watch(refreshIPStorePOD);
  final locationsQueryStore = ref.watch(locationsQueryStorePOD);
  final recentLocationsStore = ref.watch(recentLocationsStorePOD);
  final locationsService = ref.watch(locationsServicePOD);
  final unavailableLocationsStore = ref.watch(unavailableLocationsStorePOD);
  final userIntentsStore = ref.watch(userIntentsStorePOD);
  final connectionsLimitStore = ref.watch(connectionsLimitStorePOD);
  final wireguardRepository = ref.watch(wireguardRepositoryPOD);
  final openVpnRepository = ref.watch(openVpnRepositoryPOD);
  final vlessRepository = ref.watch(vlessRepositoryPOD);
  final protocolStore = ref.watch(vpnProtocolStorePOD);
  final connectionDecisionStore = ref.watch(connectionDecisionStorePOD);
  final ipRefreshExhaustionStore = ref.watch(ipRefreshExhaustionStorePOD);
  final udpBlockedSuggestionStore = ref.watch(udpBlockedSuggestionStorePOD);

  final vpnStore = VpnStore(
    settings: ref.watch(connectionSettingsRepositoryPOD),
    externalApiService: externalApiService,
    connectionUpdates: ConnectionUpdates(
      mqtt: mqttService,
      api: ref.watch(apiServicePOD),
      logger: logger,
    ),
    locationsStore: locationsStore,
    subscriptionStore: subscriptionStore,
    logger: logger,
    analyticsStore: analyticsStore,
    authSessionStore: authSessionStore,
    realIPInfo: realIPInfoStore,
    dnsStore: dnsStore,
    refreshIPStore: refreshIPStore,
    locationsQueryStore: locationsQueryStore,
    recentLocationsStore: recentLocationsStore,
    locationsService: locationsService,
    unavailableLocationsStore: unavailableLocationsStore,
    userIntentsStore: userIntentsStore,
    connectionsLimitStore: connectionsLimitStore,
    wireguardRepository: wireguardRepository,
    openVpnRepository: openVpnRepository,
    vlessRepository: vlessRepository,
    protocolStore: protocolStore,
    connectionDecisionStore: connectionDecisionStore,
    ipRefreshExhaustionStore: ipRefreshExhaustionStore,
    ipRefreshCooldownStore: ref.watch(ipRefreshCooldownStorePOD),
    udpBlockedSuggestionStore: udpBlockedSuggestionStore,
    remoteConfigStore: ref.watch(remoteConfigStorePOD),
  );
  final hapticReaction = connectHapticReaction(vpnStore);
  ref.onDispose(hapticReaction.call);

  return vpnStore;
});

final selectedLocationStorePOD = Provider<SelectedLocationStore>((ref) => SelectedLocationStore());

final locationsQueryStorePOD = Provider<LocationsQueryStore>((ref) {
  final settings = ref.watch(appSettingsRepositoryPOD);
  final analyticsStore = ref.watch(analyticsStorePOD);
  final localeStore = ref.watch(localeStorePOD);
  final store = LocationsQueryStore(settings, analyticsStore, localeStore);

  ref.onDispose(store.dispose);

  return store;
});

final locationsStorePOD = Provider<LocationsStore>((ref) {
  final filterService = ref.watch(filterServicePOD);
  final locationsService = ref.watch(locationsServicePOD);
  final logger = ref.watch(loggerPOD);

  final queryStore = ref.watch(locationsQueryStorePOD);
  final remoteConfigStore = ref.watch(remoteConfigStorePOD);
  final localeStore = ref.watch(localeStorePOD);

  final authSessionStore = ref.watch(authSessionStorePOD);

  final store = LocationsStore(
    ref.watch(locationsRepositoryPOD),
    filterService,
    locationsService,
    logger,
    remoteConfigStore,
    queryStore,
    localeStore,
    authSessionStore,
  );

  ref.onDispose(store.dispose);

  return store;
});

final recentLocationsStorePOD = Provider<RecentLocationsStore>((ref) {
  final filterService = ref.watch(filterServicePOD);
  final queryStore = ref.watch(locationsQueryStorePOD);
  final localeStore = ref.watch(localeStorePOD);
  final remoteConfigStore = ref.watch(remoteConfigStorePOD);
  final locationsStore = ref.watch(locationsStorePOD);

  final store = RecentLocationsStore(
    ref.watch(recentLocationsRepositoryPOD),
    filterService,
    queryStore,
    remoteConfigStore,
    locationsStore,
    localeStore,
  );

  ref.onDispose(store.dispose);

  return store;
});

final favoriteIpsStorePOD = Provider<FavoriteIpsStore>((ref) {
  final store = FavoriteIpsStore(
    ref.watch(favoriteIpsRepositoryPOD),
    ref.watch(subscriptionStorePOD),
    ref.watch(remoteConfigStorePOD),
    ref.watch(analyticsStorePOD),
  );

  ref.onDispose(store.dispose);

  return store;
});

final unavailableLocationsStorePOD = Provider<UnavailableLocationsStore>((ref) {
  final store = UnavailableLocationsStore(ref.watch(locationsStorePOD));
  ref.onDispose(store.dispose);

  return store;
});

final subscriptionStorePOD = Provider<SubscriptionStore>((ref) {
  final api = ref.watch(vpnApiPOD);
  final subscriptionService = ref.read(subscriptionServicePOD);
  final authSessionStore = ref.watch(authSessionStorePOD);
  final analyticsStore = ref.watch(analyticsStorePOD);
  final remoteConfigStore = ref.watch(remoteConfigStorePOD);
  final configStore = ref.watch(subscriptionConfigStorePOD);

  final store = SubscriptionStore(
    api: api,
    subscriptionService: subscriptionService,
    authSessionStore: authSessionStore,
    analyticsStore: analyticsStore,
    remoteConfigStore: remoteConfigStore,
    configStore: configStore,
  );
  ref.onDispose(store.dispose);
  return store;
});

final subscriptionCancellationStorePOD = Provider<SubscriptionCancellationStore>(
  (ref) => SubscriptionCancellationStore(
    analyticsStore: ref.watch(analyticsStorePOD),
    subscriptionStore: ref.watch(subscriptionStorePOD),
    subscriptionService: ref.watch(subscriptionServicePOD),
    remoteConfigStore: ref.watch(remoteConfigStorePOD),
  ),
);

final analyticsInitPOD = FutureProvider.family<void, FirebaseOptions?>((ref, options) async {
  if (options == null) {
    return;
  }
  await Firebase.initializeApp(options: options);
});

final analyticsStorePOD = Provider<AnalyticsStore>((ref) {
  if (_isWindowsOrLinux()) {
    return AnalyticsStoreWindows(
      measurementId: Env.measurementId,
      apiSecret: Env.apiSecret,
      deviceIDStore: ref.watch(deviceIDStorePOD),
    );
  }

  return AnalyticsStoreFirebase(
    deviceIDStore: ref.watch(deviceIDStorePOD),
    crashlytics: ref.watch(crashlyticsRepositoryPOD),
  );
});

class IsAppWindowFocusedNotifier extends Notifier<bool> {
  @override
  bool build() => true;

  bool get focused => state;
  set focused(bool value) => state = value;
}

final isAppWindowFocused = NotifierProvider<IsAppWindowFocusedNotifier, bool>(
  IsAppWindowFocusedNotifier.new,
);

final subscriptionOnboardingStorePOD = Provider<SubscriptionOnboardingStore>((ref) {
  final analyticsStore = ref.watch(analyticsStorePOD);
  final subscriptionStore = ref.watch(subscriptionStorePOD);
  final remoteConfigStore = ref.watch(remoteConfigStorePOD);

  return SubscriptionOnboardingStore(
    analyticsStore: analyticsStore,
    subscriptionStore: subscriptionStore,
    prompts: ref.watch(promptsRepositoryPOD),
    remoteConfigStore: remoteConfigStore,
  );
});

final userPreferencesStorePOD = Provider<UserPreferencesStore>((ref) {
  final apiService = ref.watch(apiServicePOD);
  final analyticsStore = ref.watch(analyticsStorePOD);
  final realIPInfoStore = ref.watch(realIPInfoStorePOD);
  final pushNotificationsStore = ref.watch(pushNotificationsStorePOD);
  final authSessionStore = ref.watch(authSessionStorePOD);
  final subscriptionStore = ref.watch(subscriptionStorePOD);
  final subscriptionOnboardingStore = ref.watch(subscriptionOnboardingStorePOD);
  final remoteConfigStore = ref.watch(remoteConfigStorePOD);

  final store = UserPreferencesStore(
    apiService: apiService,
    analyticsStore: analyticsStore,
    realIPInfo: realIPInfoStore,
    prompts: ref.watch(promptsRepositoryPOD),
    pushNotificationsStore: pushNotificationsStore,
    authSessionStore: authSessionStore,
    subscriptionStore: subscriptionStore,
    subscriptionOnboardingStore: subscriptionOnboardingStore,
    remoteConfigStore: remoteConfigStore,
  );
  ref.onDispose(store.dispose);
  return store;
});

final configCatUserStorePOD = Provider<ConfigCatUserStore>((ref) {
  final authSessionStore = ref.watch(authSessionStorePOD);
  final ipInfoStore = ref.watch(realIPInfoStorePOD);
  final subscriptionStore = ref.watch(subscriptionStorePOD);
  final logger = ref.watch(loggerPOD);

  final store = ConfigCatUserStore(authSessionStore, ipInfoStore, subscriptionStore, logger);

  ref.onDispose(store.dispose);

  return store;
});

final remoteConfigStorePOD = Provider<RemoteConfigStore>((ref) {
  final client = ref.watch(remoteConfigClientPOD);
  final logger = ref.watch(loggerPOD);
  return RemoteConfigStore(client, logger, isDev: Env.flavor.isDev);
});

final abTestingStorePOD = Provider<ABTestingStore>((ref) {
  final client = ref.watch(abTestingClientPOD);
  final logger = ref.watch(loggerPOD);
  final analyticsStore = ref.watch(analyticsStorePOD);

  return ABTestingStore(client, logger, analyticsStore);
});

final bannersStorePOD = Provider<BannersStore>(
  (ref) => BannersStore(
    ref.watch(promptsRepositoryPOD),
    ref.watch(subscriptionStorePOD),
    ref.watch(authSessionStorePOD),
    ref.watch(connectionsLimitStorePOD),
    ref.watch(updateAvailableStorePOD),
    ref.watch(vpnStorePOD),
  ),
);

final residentialEducationStorePOD = Provider<ResidentialEducationStore>(
  (ref) => ResidentialEducationStore(ref.watch(localDBServicePOD)),
);

final realIPInfoStorePOD = Provider<RealIPInfoStore>(
  (ref) => RealIPInfoStore(ref.watch(ipInfoRepositoryPOD), ref.watch(analyticsStorePOD)),
);

final deviceIDStorePOD = Provider<DeviceIDStore>(
  (ref) => DeviceIDStore(repository: ref.watch(deviceIdRepositoryPOD)),
);

final latLngStorePOD = Provider<LatLngStore>((ref) {
  final assetsService = ref.watch(assetsServicePOD);
  return LatLngStore(assetsService);
});

final networkStatisticsStorePOD = Provider.autoDispose<NetworkStatisticsStore>((ref) {
  final vpnStore = ref.watch(vpnStorePOD);
  final store = NetworkStatisticsStore(vpnStore, pollInterval: const Duration(seconds: 1));
  ref.onDispose(store.disposeStore);
  return store;
});

final updateAvailableStorePOD = Provider<UpdateAvailableStore>((ref) {
  final remoteConfigStore = ref.watch(remoteConfigStorePOD);
  return UpdateAvailableStore(remoteConfigStore, Env.buildInfo);
});

final userIntentsStorePOD = Provider<UserIntentsStore>((ref) {
  final apiService = ref.watch(apiServicePOD);
  final realIPInfoStore = ref.watch(realIPInfoStorePOD);
  final locationsStore = ref.watch(locationsStorePOD);
  final remoteConfigStore = ref.watch(remoteConfigStorePOD);

  final store = UserIntentsStore(apiService, realIPInfoStore, locationsStore, remoteConfigStore);

  ref.onDispose(store.dispose);
  return store;
});

final dnsStorePOD = Provider<DNSStore>(
  (ref) => DNSStore(
    ref.watch(connectionSettingsRepositoryPOD),
    ref.watch(remoteConfigStorePOD),
    ref.watch(loggerPOD),
    ref.watch(authSessionStorePOD),
    ref.watch(subscriptionStorePOD),
  ),
);

final refreshIPStorePOD = Provider<RefreshIPStore>(
  (ref) => RefreshIPStore(
    ref.watch(connectionSettingsRepositoryPOD),
    ref.watch(loggerPOD),
    ref.watch(authSessionStorePOD),
  ),
);

final ipRefreshExhaustionStorePOD = Provider<IpRefreshExhaustionStore>(
  (ref) => IpRefreshExhaustionStore(ref.watch(analyticsStorePOD)),
);

final ipRefreshCooldownStorePOD = Provider<IpRefreshCooldownStore>(
  (ref) => IpRefreshCooldownStore(),
);

final udpBlockedSuggestionStorePOD = Provider<UdpBlockedSuggestionStore>(
  (ref) => UdpBlockedSuggestionStore(
    ref.watch(remoteConfigStorePOD),
    ref.watch(vpnProtocolStorePOD),
    ref.watch(authSessionStorePOD),
    ref.watch(analyticsStorePOD),
  ),
);

final newsCenterStorePOD = Provider<NewsCenterStore>(
  (ref) => NewsCenterStore(ref.watch(newsCenterServicePOD), ref.watch(loggerPOD)),
);

final newsCenterRefreshStorePOD = Provider<NewsCenterRefreshStore>((ref) {
  final store = NewsCenterRefreshStore(
    ref.watch(newsCenterStorePOD),
    ref.watch(remoteConfigStorePOD),
  );
  ref.onDispose(store.dispose);
  return store;
});

final tunnelHealthStorePOD = Provider<TunnelHealthStore>((ref) {
  final store = TunnelHealthStore(
    ref.watch(tunnelHealthProbePOD),
    ref.watch(tunnelHealthReporterPOD),
    ref.watch(vpnStorePOD),
    ref.watch(vpnProtocolStorePOD),
    ref.watch(remoteConfigStorePOD),
    ref.watch(analyticsStorePOD),
    ref.watch(loggerPOD),
    () => ref.read(authSessionStorePOD).isAuthenticated,
  );

  // Not optional: without it an invalidate leaves the observer on
  // WidgetsBinding, so every logout/login cycle adds another live one.
  ref.onDispose(store.dispose);

  return store;
});

final diagnosticsStorePOD = Provider.autoDispose<DiagnosticsStore>(
  (ref) => DiagnosticsStore(
    probe: ref.watch(diagnosticsProbePOD),
    tunnelProbe: ref.watch(tunnelHealthProbePOD),
    mqtt: ref.watch(vpnApiMQTTPOD),
    vpnStore: ref.watch(vpnStorePOD),
    protocolStore: ref.watch(vpnProtocolStorePOD),
    dnsStore: ref.watch(dnsStorePOD),
    authSessionStore: ref.watch(authSessionStorePOD),
    subscriptionStore: ref.watch(subscriptionStorePOD),
    pushNotificationsStore: ref.watch(pushNotificationsStorePOD),
    updateAvailableStore: ref.watch(updateAvailableStorePOD),
    remoteConfigStore: ref.watch(remoteConfigStorePOD),
    realIPInfoStore: ref.watch(realIPInfoStorePOD),
    analyticsStore: ref.watch(analyticsStorePOD),
    logger: ref.watch(loggerPOD),
    buildInfo: Env.buildInfo,
    device: deviceSummary(),
    hasVpnPermission: hasVpnPermission(),
  ),
);

final subscriptionUpgradeStorePOD = Provider<SubscriptionUpgradeStore>(
  (ref) => SubscriptionUpgradeStore(
    ref.watch(subscriptionStorePOD),
    ref.watch(subscriptionPlansStorePOD),
  ),
);

final connectionsLimitStorePOD = Provider<ConnectionsLimitStore>((ref) => ConnectionsLimitStore());

final connectionDecisionStorePOD = Provider<ConnectionDecisionStore>(
  (ref) => ConnectionDecisionStore(
    locationsStore: ref.watch(locationsStorePOD),
    recentLocationsStore: ref.watch(recentLocationsStorePOD),
    userIntentsStore: ref.watch(userIntentsStorePOD),
  ),
);

final vpnProtocolStorePOD = Provider<VpnProtocolStore>((ref) {
  final settings = ref.watch(connectionSettingsRepositoryPOD);
  final analyticsStore = ref.watch(analyticsStorePOD);
  final remoteConfigStore = ref.watch(remoteConfigStorePOD);
  final authSessionStore = ref.watch(authSessionStorePOD);
  final store = VpnProtocolStore(settings, analyticsStore, remoteConfigStore, authSessionStore);
  ref.onDispose(store.disposeStore);
  return store;
});

final connectionDisplayStorePOD = Provider<ConnectionDisplayStore>(
  (ref) => ConnectionDisplayStore(
    ref.watch(vpnStorePOD),
    ref.watch(locationsStorePOD),
    ref.watch(selectedLocationStorePOD),
    ref.watch(unavailableLocationsStorePOD),
  ),
);

final subscriptionPlansStorePOD = Provider<SubscriptionPlansStore>((ref) {
  final subscriptionService = ref.read(subscriptionServicePOD);
  final subscriptionStore = ref.watch(subscriptionStorePOD);
  final remoteConfigStore = ref.watch(remoteConfigStorePOD);
  final inAppPurchase = ref.read(inAppPurchasePOD);

  final store = SubscriptionPlansStore(
    subscriptionService,
    subscriptionStore,
    remoteConfigStore,
    inAppPurchase,
  );

  ref.onDispose(store.dispose);

  return store;
});

final subscriptionPurchaseStorePOD = Provider<SubscriptionPurchaseStore>((ref) {
  final inAppPurchase = ref.read(inAppPurchasePOD);
  final subscriptionService = ref.read(subscriptionServicePOD);
  final logger = ref.watch(loggerPOD);
  final analyticsStore = ref.watch(analyticsStorePOD);
  final authSessionStore = ref.watch(authSessionStorePOD);
  final subscriptionStore = ref.watch(subscriptionStorePOD);
  final subscriptionPlansStore = ref.watch(subscriptionPlansStorePOD);

  final store = SubscriptionPurchaseStore(
    inAppPurchase,
    subscriptionService,
    logger,
    analyticsStore,
    authSessionStore,
    subscriptionStore,
    subscriptionPlansStore,
  );

  ref.onDispose(store.dispose);

  return store;
});

final smartRefreshStorePOD = Provider<SmartRefreshStore>((ref) {
  final locationsStore = ref.watch(locationsStorePOD);
  final subscriptionStore = ref.watch(subscriptionStorePOD);
  final authSessionStore = ref.watch(authSessionStorePOD);
  final termsConditionsStore = ref.watch(termsConditionsStorePOD);
  final realIPInfoStore = ref.watch(realIPInfoStorePOD);
  final logger = ref.watch(loggerPOD);

  final store = SmartRefreshStore(
    locationsStore,
    subscriptionStore,
    authSessionStore,
    termsConditionsStore,
    realIPInfoStore,
    logger,
  );

  ref.onDispose(store.dispose);

  return store;
});

final subscriptionConfigStorePOD = Provider<SubscriptionConfigStore>((ref) {
  final subscriptionService = ref.read(subscriptionServicePOD);
  final authSessionStore = ref.watch(authSessionStorePOD);

  final store = SubscriptionConfigStore(authSessionStore, subscriptionService);

  ref.onDispose(store.dispose);

  return store;
});

final promotionalContentStorePOD = Provider<PromotionalContentStore>((ref) {
  final remoteConfigStore = ref.watch(remoteConfigStorePOD);
  return PromotionalContentStore(remoteConfigStore);
});

final pushNotificationsStorePOD = Provider<PushNotificationsStore>((ref) {
  final store = PushNotificationsStore(
    ref.watch(loggerPOD),
    ref.watch(pushNotificationsRepositoryPOD),
    ref.watch(analyticsStorePOD),
    ref.watch(promptsRepositoryPOD),
    ref.watch(remoteConfigStorePOD),
  );

  ref.onDispose(store.dispose);

  return store;
});

final notifierRegistrationStorePOD = Provider<NotifierRegistrationStore>((ref) {
  final store = NotifierRegistrationStore(
    ref.watch(authSessionStorePOD),
    ref.watch(realIPInfoStorePOD),
    ref.watch(subscriptionStorePOD),
    ref.watch(remoteConfigStorePOD),
    ref.watch(pushNotificationsRepositoryPOD),
    ref.watch(notifierServicePOD),
    ref.watch(notifierRegistrationRepositoryPOD),
    ref.watch(analyticsStorePOD),
    ref.watch(loggerPOD),
  );

  ref.onDispose(store.dispose);

  return store;
});

final reviewPromptStorePOD = Provider<ReviewPromptStore>((ref) {
  // Best-effort crash suppression: Crashlytics only runs where Firebase is
  // initialised (mobile). Fetched once asynchronously and read synchronously by
  // the store; it's only needed when a session later completes.
  var crashedRecently = false;
  if (Platform.isAndroid || Platform.isIOS) {
    final crashlytics = ref.watch(crashlyticsRepositoryPOD);
    unawaited(
      crashlytics.didCrashOnPreviousExecution().then((crashed) => crashedRecently = crashed),
    );
  }

  final store = ReviewPromptStore(
    prefs: ref.watch(reviewPromptRepositoryPOD),
    remoteConfigStore: ref.watch(remoteConfigStorePOD),
    analyticsStore: ref.watch(analyticsStorePOD),
    vpnStore: ref.watch(vpnStorePOD),
    authSessionStore: ref.watch(authSessionStorePOD),
    subscriptionStore: ref.watch(subscriptionStorePOD),
    abTestingStore: ref.watch(abTestingStorePOD),
    didCrashRecently: () => crashedRecently,
    canShowNativeReview: InAppReviewService().isAvailable,
    nativeReviewSupported: () => InAppReviewService().supportsNativeReview,
  )..init();

  ref.onDispose(store.dispose);

  return store;
});

final termsConditionsStorePOD = Provider<TermsConditionsStore>((ref) {
  final termsConditionsRepository = ref.watch(termsConditionsRepositoryPOD);
  final themeStore = ref.watch(themeStorePOD);
  final termsConditionsStore = TermsConditionsStore(
    termsConditionsRepository: termsConditionsRepository,
    themeStore: themeStore,
    authSessionStore: ref.watch(authSessionStorePOD),
    remoteConfigStore: ref.watch(remoteConfigStorePOD),
    analyticsStore: ref.watch(analyticsStorePOD),
  );
  ref.onDispose(termsConditionsStore.dispose);
  return termsConditionsStore;
});

bool _isWindowsOrLinux() => Platform.isWindows || Platform.isLinux;
