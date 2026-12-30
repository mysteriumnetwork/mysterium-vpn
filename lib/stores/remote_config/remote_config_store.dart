import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:mobx/mobx.dart';
import 'package:mysterium_vpn/common/constants/constants.dart';
import 'package:mysterium_vpn/common/extensions/string.dart';
import 'package:mysterium_vpn/env.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/stores/stores.dart';

part 'remote_config_store.g.dart';

enum _FeatureToggleKey {
  isServiceAvailable,
  isServiceAvailableMessage,
  hideDeleteAccount,
  minAndroidBuildNumber,
  minIosBuildNumber,
  minWindowsStandAloneBuildNumber,
  minMacosBuildNumber,
  hideMalwareBlocker,
  hideNotSafeContentBlocker,
  malwareBlockerDnsAddress,
  notSafeContentBlockerDnsAddress,
  mqttExperiment,
  locationsRefreshInterval,
  hideResetAppSetting,
  browseUnauthenticated,
  shouldCheckUdp,
  latestStableAppVersion,
  cancelSurveyOptions,
  pauseSubscriptionEnabled,
  useStoreVersionChecker,
  enableQaHelpers,
  showCitiesAndStates,
  countriesWithCitiesOnMap,
  showUserIntents,
  userIntentBlacklist,
  userIntentsRefreshInterval,
  recentLocationsLimit,
  mapConfig,
  isProtocolPickerAvailable,
  vlessEnabled,
  planFeatures,
  plansBestValue,
  upgradeSubscriptionPage,
  manageSubscriptionPage,
  cancelSubscriptionPage,
  promotionalBannerContent,
  pushNotifPermissionPromptCooldown,
  checkoutWebRedirectUrl,
  gatewaysSupportingUpgrade,
  pricingMonthly,
  countriesWithStates,
  hideReedemCode,
  canShowNoSubsOnboardingFlow,
  residentialEducationConnectThreshold,
  residentialReminderIntervalMinutes,
  reviewPromptConfig,
  canShowSubscriptionOnboardingFlow,
  locationsPullToRefreshEnabled,
  locationsRefreshButtonEnabled,
  newsCenterEnabled,
  newsCenterRefreshIntervalMinutes,
  termsConditionsEnabled,
  showApiVersion,
  favoriteLocationsEnabled,
  tunnelHealthConfig,
  pushNotificationsEnabled,
  domainDiscoveryConfig,
  switchThroughTunnelEnabled,
  splitTunnelingEnabled,
  splitTunnelingWindowsEnabled,
}

class RemoteConfigStore = RemoteConfigStoreBase with _$RemoteConfigStore;

abstract class RemoteConfigStoreBase extends ConfigCatStore with Store {
  RemoteConfigStoreBase(super.client, super.logger, {bool isDev = false}) : _isDev = isDev;

  final bool _isDev;

  final _rejected = <_FeatureToggleKey, Object?>{};

  // Expected, not a crash: warns once per value, as getters re-run outside reactions.
  T _reject<T>(_FeatureToggleKey key, Object? value, T fallback, [Object? error]) {
    if (value != null && _rejected[key] != value) {
      _rejected[key] = value;
      logger.warning('Ignoring remote config ${key.name}: ${error ?? value}');
    }
    return fallback;
  }

  bool _bool(_FeatureToggleKey key, bool fallback) => switch (config[key.name]) {
    final bool value => value,
    final other => _reject(key, other, fallback),
  };

  /// Trimmed; a blank value counts as unset.
  String _string(_FeatureToggleKey key, String fallback) => switch (config[key.name]) {
    final String value when value.trim().isNotEmpty => value.trim(),
    String() => fallback,
    final other => _reject(key, other, fallback),
  };

  /// [fallback] also replaces a value below [min].
  int _int(_FeatureToggleKey key, int fallback, {int min = 0}) => switch (config[key.name]) {
    final int value when value >= min => value,
    final other => _reject(key, other, fallback),
  };

  /// [fallback] when unset, blank, null, or not what [parse] expects.
  T _json<T>(_FeatureToggleKey key, T fallback, T Function(Object json) parse) {
    final raw = config[key.name]?.toString();
    if (raw == null || raw.trim().isEmpty) {
      return fallback;
    }
    try {
      return switch (jsonDecode(raw)) {
        final Object json => parse(json),
        _ => fallback,
      };
    } catch (e) {
      return _reject(key, raw, fallback, e);
    }
  }

  static Set<String> _toStringSet(Object json) => (json as List).map((it) => it.toString()).toSet();

  @computed
  bool get isServiceAvailable => _bool(_FeatureToggleKey.isServiceAvailable, true);

  @computed
  String get isServiceAvailableMessage => _string(
    _FeatureToggleKey.isServiceAvailableMessage,
    'Service is not available. Please try again later.',
  );

  @computed
  bool get hideDeleteAccount => _bool(_FeatureToggleKey.hideDeleteAccount, false);

  @computed
  String get minMacosBuildNumber => _string(_FeatureToggleKey.minMacosBuildNumber, '0');

  /// Governs every Windows user; the name predates retiring the Store build.
  @computed
  String get minWindowsStandAloneBuildNumber =>
      _string(_FeatureToggleKey.minWindowsStandAloneBuildNumber, '0');

  @computed
  String get minAndroidBuildNumber => _string(_FeatureToggleKey.minAndroidBuildNumber, '0');

  @computed
  String get minIosBuildNumber => _string(_FeatureToggleKey.minIosBuildNumber, '0');

  @computed
  bool get hideMalwareBlocker => _bool(_FeatureToggleKey.hideMalwareBlocker, false);

  @computed
  bool get hideNotSafeContentBlocker => _bool(_FeatureToggleKey.hideNotSafeContentBlocker, false);

  @computed
  String get malwareBlockerDnsAddress =>
      _string(_FeatureToggleKey.malwareBlockerDnsAddress, malwareContentBlockerDomainAddress);

  @computed
  String get notSafeContentBlockerDnsAddress => _string(
    _FeatureToggleKey.notSafeContentBlockerDnsAddress,
    notSafeContentBlockerDomainAddress,
  );

  @computed
  bool get mqttExperiment => _bool(_FeatureToggleKey.mqttExperiment, false);

  // Feeds a periodic timer, so zero would poll without pause.
  @computed
  Duration get locationsRefreshInterval =>
      Duration(seconds: _int(_FeatureToggleKey.locationsRefreshInterval, 600, min: 1));

  @computed
  bool get hideResetAppSetting => _bool(_FeatureToggleKey.hideResetAppSetting, false);

  @computed
  bool get browseUnauthenticated => _bool(_FeatureToggleKey.browseUnauthenticated, false);

  @computed
  bool get shouldCheckUdp => _bool(_FeatureToggleKey.shouldCheckUdp, true);

  @computed
  String get latestStableAppVersion => _string(_FeatureToggleKey.latestStableAppVersion, '2.0.2');

  @computed
  Set<String>? get cancelSubscriptionReasonKeys =>
      _json<Set<String>?>(_FeatureToggleKey.cancelSurveyOptions, null, _toStringSet);

  @computed
  bool get pauseSubscriptionEnabled => _bool(_FeatureToggleKey.pauseSubscriptionEnabled, false);

  @computed
  bool get useStoreVersionChecker => _bool(_FeatureToggleKey.useStoreVersionChecker, true);

  @computed
  bool get enableQaHelpers => _bool(_FeatureToggleKey.enableQaHelpers, _isDev);

  @computed
  bool get showCitiesAndStates => _bool(_FeatureToggleKey.showCitiesAndStates, false);

  /// Whether pull-to-refresh on the locations list is enabled.
  @computed
  bool get locationsPullToRefreshEnabled =>
      _bool(_FeatureToggleKey.locationsPullToRefreshEnabled, true);

  /// Whether the favorites heart is shown on the main IP card. Defaults to
  /// `false` — the button is an inert placeholder until the favorites feature
  /// ships; ConfigCat turns it on for testers.
  @computed
  bool get favoriteLocationsEnabled => _bool(_FeatureToggleKey.favoriteLocationsEnabled, false);

  /// Whether the app checks for updated terms and conditions. Defaults to
  /// `true` (on in dev and prod); ConfigCat can flip it to `false` as a kill
  /// switch.
  @computed
  bool get termsConditionsEnabled => _bool(_FeatureToggleKey.termsConditionsEnabled, true);

  /// Whether the News Center feature (bell entry point + feed page) is enabled.
  /// Defaults to `true` (on in dev and prod); ConfigCat can flip it to `false`
  /// as a kill switch.
  @computed
  bool get newsCenterEnabled => _bool(_FeatureToggleKey.newsCenterEnabled, true);

  /// Kill switch for Notifier traffic. Does not gate permission prompts or FCM,
  /// and does not unsubscribe devices already registered with Notifier.
  @computed
  bool get pushNotificationsEnabled => _bool(_FeatureToggleKey.pushNotificationsEnabled, true);

  /// Notifier is reachable only when it is both built in and switched on.
  @computed
  bool get notifierEnabled => Env.notifierConfigured && pushNotificationsEnabled;

  /// Kill switch: off, a switch tears the tunnel down before it asks for the next config.
  @computed
  bool get switchThroughTunnelEnabled => _bool(_FeatureToggleKey.switchThroughTunnelEnabled, true);

  /// Lets apps skip the VPN, on Android; on by default in the dev flavor only.
  @computed
  bool get splitTunnelingEnabled => _bool(_FeatureToggleKey.splitTunnelingEnabled, _isDev);

  /// Lets apps skip the VPN on Windows, or be the only ones to use it; on by default in the dev
  /// flavor only.
  @computed
  bool get splitTunnelingWindowsEnabled =>
      _bool(_FeatureToggleKey.splitTunnelingWindowsEnabled, _isDev);

  /// How long the app must stay backgrounded before the News Center feed is
  /// auto-refreshed on resume, in minutes. `0` disables the auto-refresh.
  @computed
  int get newsCenterRefreshIntervalMinutes =>
      _int(_FeatureToggleKey.newsCenterRefreshIntervalMinutes, 30);

  /// Tunables for the resume-time tunnel health check, as one JSON value.
  /// The defaults ship the feature disabled.
  @computed
  TunnelHealthConfig get tunnelHealthConfig => _json(
    _FeatureToggleKey.tunnelHealthConfig,
    const TunnelHealthConfig(),
    (json) => TunnelHealthConfig.fromJson(json as Map<String, dynamic>),
  );

  Object? _discoveryRaw;
  DiscoveryTuning _discoveryTuning = const DiscoveryTuning();

  /// Domain discovery tunables as one JSON value.
  // Not @computed: read on every request, so the decode is memoised by hand.
  DiscoveryTuning get domainDiscoveryConfig {
    final raw = config[_FeatureToggleKey.domainDiscoveryConfig.name];
    if (raw != _discoveryRaw) {
      _discoveryRaw = raw;
      _discoveryTuning = _json(
        _FeatureToggleKey.domainDiscoveryConfig,
        const DiscoveryTuning(),
        (json) => DiscoveryTuning.fromJson(json as Map<String, dynamic>),
      );
    }
    return _discoveryTuning;
  }

  /// Whether the per-tab refresh icon button on the locations list is enabled.
  @computed
  bool get locationsRefreshButtonEnabled =>
      _bool(_FeatureToggleKey.locationsRefreshButtonEnabled, true);

  @computed
  Set<String> get countriesWithCitiesOnMap =>
      _json(_FeatureToggleKey.countriesWithCitiesOnMap, const <String>{}, _toStringSet);

  @computed
  bool get showUserIntents => _bool(_FeatureToggleKey.showUserIntents, false);

  @computed
  Set<UserIntent> get userIntentBlacklist => _json(
    _FeatureToggleKey.userIntentBlacklist,
    const <UserIntent>{},
    (json) => _toStringSet(json)
        .map((key) => UserIntent.values.firstWhereOrNull((it) => it.key == key || it.name == key))
        .nonNulls
        .toSet(),
  );

  // Feeds a periodic timer, so zero would poll without pause.
  @computed
  Duration get userIntentsRefreshInterval =>
      Duration(seconds: _int(_FeatureToggleKey.userIntentsRefreshInterval, 600, min: 1));

  @computed
  int get recentLocationsLimit => _int(_FeatureToggleKey.recentLocationsLimit, 5);

  @computed
  MapConfig get mapConfig => _json(
    _FeatureToggleKey.mapConfig,
    const MapConfig(),
    (json) => MapConfig.fromJson(json as Map<String, dynamic>),
  );

  @computed
  bool get isProtocolPickerAvailable => _bool(_FeatureToggleKey.isProtocolPickerAvailable, false);

  /// Gates VLESS in the protocol picker. Off by default: the tunnel exists on
  /// iOS, macOS, Android and Windows, and this is the kill switch for the
  /// rollout.
  @computed
  bool get vlessEnabled => _bool(_FeatureToggleKey.vlessEnabled, false);

  @computed
  List<SubscriptionPlanFeatures> get planFeatures => _json(
    _FeatureToggleKey.planFeatures,
    _defaultPlanFeatures,
    (json) => (json as List)
        .map((it) => SubscriptionPlanFeatures.fromJson(it as Map<String, dynamic>))
        .toList(),
  );

  static final _defaultPlanFeatures = List<SubscriptionPlanFeatures>.unmodifiable([
    SubscriptionPlanFeatures(
      name: 'subscriptionPlanNameBasic',
      planIds: {'plan_monthly_basic', 'plan_yearly_basic'},
      previewFeatures: {
        'subscriptionPlanPF1Basic',
        'subscriptionPlanPF2Basic',
        'subscriptionPlanPF3Basic',
        'subscriptionPlanPF4Basic',
      },
      detailedFeatures: {
        'subscriptionPlanMoneyBack': true,
        'subscriptionPlanDevicesSecured': 6,
        'subscriptionPlanSupportedCountries': 57,
        'subscriptionPlanServers': 10,
        'subscriptionPlanWireGuard': true,
        'subscriptionPlanDoubleVPN': true,
        'subscriptionPlanResidentialIPs': false,
        'subscriptionPlanCityLevel': false,
        'subscriptionPlanMalwareBlocker': false,
      },
    ),
    SubscriptionPlanFeatures(
      name: 'subscriptionPlanNamePlus',
      planIds: {'plan_monthly_plus', 'plan_yearly_plus'},
      previewFeatures: {
        'subscriptionPlanPF1Plus',
        'subscriptionPlanPF2Plus',
        'subscriptionPlanPF3Plus',
        'subscriptionPlanPF4Plus',
        'subscriptionPlanPF5Plus',
        'subscriptionPlanPF6Plus',
      },
      detailedFeatures: {
        'subscriptionPlanMoneyBack': true,
        'subscriptionPlanDevicesSecured': 10,
        'subscriptionPlanSupportedCountries': '100+',
        'subscriptionPlanServers': 100,
        'subscriptionPlanWireGuard': true,
        'subscriptionPlanDoubleVPN': true,
        'subscriptionPlanResidentialIPs': '7.500+',
        'subscriptionPlanCityLevel': true,
        'subscriptionPlanMalwareBlocker': false,
      },
    ),
  ]);

  @computed
  Set<String> get plansBestValue =>
      _json(_FeatureToggleKey.plansBestValue, _defaultBestValuePlans, _toStringSet);

  static const _defaultBestValuePlans = {
    'plan_monthly',
    'plan_yearly',
    'plan_yearly_plus',
    'plan_monthly_plus',
  };

  @computed
  String get upgradeSubscriptionPage =>
      _string(_FeatureToggleKey.upgradeSubscriptionPage, Env.upgradeSubscriptionPage.trim());

  @computed
  String get manageSubscriptionPage =>
      _string(_FeatureToggleKey.manageSubscriptionPage, Env.manageSubscriptionPage.trim());

  @computed
  String get cancelSubscriptionPage =>
      _string(_FeatureToggleKey.cancelSubscriptionPage, Env.cancelSubscriptionPage.trim());

  @computed
  PromotionalBanner? get promotionalBanner => _json<PromotionalBanner?>(
    _FeatureToggleKey.promotionalBannerContent,
    null,
    (json) => PromotionalBanner.fromJson(json as Map<String, dynamic>),
  );

  /// Cooldown period (in hours) for prompting the user for push notification permission
  @computed
  int get pushNotifPermissionPromptCooldown =>
      _int(_FeatureToggleKey.pushNotifPermissionPromptCooldown, 24);

  // Primer, like stripe/adyen, upgrades via the web checkout.
  @computed
  Set<String> get gatewaysSupportingUpgrade => _json(
    _FeatureToggleKey.gatewaysSupportingUpgrade,
    const {'stripe', 'adyen', 'primer'},
    (json) => (json as List).map((it) => '$it'.toLowerCase()).toSet(),
  );

  @computed
  Uri get checkoutWebRedirectUrl {
    final localUri = Uri.https(Env.webAppUrl, '/checkout/payment-upgrade');
    return Uri.tryParse(_string(_FeatureToggleKey.checkoutWebRedirectUrl, '$localUri')) ?? localUri;
  }

  @computed
  bool get pricingMonthly => _bool(_FeatureToggleKey.pricingMonthly, true);

  @computed
  Set<String> get countriesWithStates => _json(
    _FeatureToggleKey.countriesWithStates,
    const <String>{},
    (json) => (json as List).map((it) => '$it'.toUpperCase()).toSet(),
  );

  @computed
  bool get hideReedemCode => _bool(_FeatureToggleKey.hideReedemCode, false);

  @computed
  bool get canShowNoSubsOnboardingFlow =>
      _bool(_FeatureToggleKey.canShowNoSubsOnboardingFlow, true);

  /// Number of residential connections required before the full education
  /// modal is shown (i.e. it shows on the Nth connect).
  @computed
  int get residentialEducationConnectThreshold =>
      _int(_FeatureToggleKey.residentialEducationConnectThreshold, 2, min: 1);

  /// Minimum number of minutes between residential-IP education reminders.
  /// In minutes (not days) so QA can set it to 1–2 minutes in ConfigCat.
  @computed
  Duration get residentialReminderInterval => Duration(
    minutes: _int(
      _FeatureToggleKey.residentialReminderIntervalMinutes,
      const Duration(days: 30).inMinutes,
      min: 1,
    ),
  );

  /// Tunables for the in-app review/feedback prompt, as one JSON value.
  @computed
  ReviewPromptConfig get reviewPromptConfig => _json(
    _FeatureToggleKey.reviewPromptConfig,
    const ReviewPromptConfig(),
    (json) => ReviewPromptConfig.fromJson(json as Map<String, dynamic>),
  );

  @computed
  bool get canShowSubscriptionOnboardingFlow =>
      _bool(_FeatureToggleKey.canShowSubscriptionOnboardingFlow, true);

  @computed
  bool get showApiVersion => _bool(_FeatureToggleKey.showApiVersion, false);

  Map<String, String> get asUserProperties =>
      config.map((key, value) => MapEntry(key.toSnakeCase, value.toString()));
}
