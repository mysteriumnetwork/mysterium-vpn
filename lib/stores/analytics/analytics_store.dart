import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:mysterium_vpn/common/constants/constants.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
import 'package:mysterium_vpn/common/extensions/extensions.dart';
import 'package:mysterium_vpn/common/extensions/map_extensions.dart';
import 'package:mysterium_vpn/common/utils/utils.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

mixin AnalyticsStore {
  final Debouncer _debouncer = Debouncer();
  final ReplayStreamController<AnalyticsLogEntry> _logStreamController = ReplayStreamController();
  final ReplayStreamController<AnalyticsUserProperty> _userPropertiesStreamController =
      ReplayStreamController();

  Future<void> logError({
    required Object err,
    StackTrace? stack,
    Object? reason,
    bool fatal = false,
  }) async {
    _logStreamController.add(
      AnalyticsLogEntry(
        type: AnalyticsLogType.error,
        message: err.toString(),
        params: {'fatal': fatal},
        timestamp: DateTime.now(),
      ),
    );
  }

  /// Reports a handled failure to Crashlytics and Sentry **without** marking it
  /// a crash.
  ///
  /// Fills the gap between the two existing paths: `logger.warning` only leaves
  /// a Crashlytics breadcrumb, while `logger.handle`/`logger.error` report as
  /// **fatal** via `CrashlyticsLoggerObserver`. Platform failures we recover
  /// from are neither — they must be visible in the dashboards without
  /// inflating the crash rate.
  ///
  /// Reserve this for genuinely unexpected failures. Routine, already-evented
  /// outcomes (an HTTP error we retry, a permission the user declined) belong in
  /// an analytics event, not here, or the signal drowns.
  Future<void> logNonFatal({required Object err, StackTrace? stack, String? reason}) async {
    if (isNonActionable(err)) {
      return;
    }
    // This runs on a caller's recovery path, so it must never throw — a broken
    // reporter would otherwise replace the failure it was meant to record.
    try {
      await logError(err: err, stack: stack, reason: reason);
    } catch (_) {}
    try {
      await Sentry.captureException(err, stackTrace: stack, hint: _sentryHint(reason));
    } catch (_) {}
  }

  Hint? _sentryHint(String? reason) => reason == null ? null : Hint.withMap({'reason': reason});

  List<NavigatorObserver> navigationObservers();

  /// GA4 parameters, stringified and truncated to GA4's limits.
  ///
  /// Shared by every sink. Desktop reports through the Measurement Protocol,
  /// which preserves JSON types, so the same field used to arrive as both
  /// `true` and `1` depending on the platform — and desktop truncated nothing.
  @protected
  Map<String, String>? ga4Parameters(Map<String, dynamic>? parameters) =>
      parameters?.map((key, value) => MapEntry(key.truncate(40), value.toString().truncate(100)));

  Future<void> logEvent(AnalyticsEvent event, {Map<String, dynamic>? parameters}) async {
    _logStreamController.add(
      AnalyticsLogEntry(
        message: event.formattedName,
        type: AnalyticsLogType.event,
        params: parameters,
        timestamp: DateTime.now(),
      ),
    );
  }

  Future<void> setUserId(String id);

  Future<void> setUserProperty(AnalyticsUserProperty property) async {
    _userPropertiesStreamController.add(property);
  }

  Future<void> setLogin([GrantType loginMethod = GrantType.email]);

  Future<void> setSearchEvent(String searchTerm) =>
      logEvent(AnalyticsEvent.search, parameters: {'search_term': searchTerm});

  Future<void> logMessage(String message) async {
    _logStreamController.add(
      AnalyticsLogEntry(
        message: message,
        type: AnalyticsLogType.message,
        timestamp: DateTime.now(),
      ),
    );
  }

  Future<void> logScreenViewed(String screenName) async {
    _logStreamController.add(
      AnalyticsLogEntry(
        message: screenName,
        type: AnalyticsLogType.screenView,
        timestamp: DateTime.now(),
      ),
    );
  }

  Future<void> logLocationsListScroll() async {
    _debouncer.debounce(() {
      logEvent(AnalyticsEvent.scrollLocations);
    }, const Duration(milliseconds: 800));
  }

  Future<void> logThemeChange(String themeMode) async {
    logEvent(AnalyticsEvent.setThemeMode, parameters: {'themeMode': themeMode});
  }

  Future<void> logLanguageChange(String language) async {
    logEvent(AnalyticsEvent.setLanguageCode, parameters: {'language': language});
  }

  Future<void> setConsents();

  Future<void> logProductSelected(String productId, List<String> productIds) async {
    AnalyticsEvent? event;
    if (productId == kAnnualPlan) {
      event = AnalyticsEvent.click1YearPlan;
    } else if (productId == kMonthlyPlan) {
      event = AnalyticsEvent.click1MonthPlan;
    } else if (productId == ksemiAnnualPlan) {
      event = AnalyticsEvent.click6MonthsPlan;
    }
    if (event != null) {
      logEvent(event, parameters: {'item_ids': productIds});
    }
  }

  Future<void> logBannerClose(BannerType banner) async {
    await logEvent(AnalyticsEvent.bannerClose, parameters: {'banner': banner.name});
  }

  Future<void> logBannerClick(BannerType banner) async {
    logEvent(AnalyticsEvent.bannerClick, parameters: {'banner': banner.name});
  }

  Future<void> logLocationTabOpen(IPType locationType) async {
    logEvent(AnalyticsEvent.locationsTabOpen, parameters: {'ip_type': locationType.name});
  }

  Future<void> logConnect(
    VPNLocation? location, {
    AnalyticsEvent? event,
    UserIntent? intent,
  }) async {
    await logEvent(
      AnalyticsEvent.connectToVpn,
      parameters: location != null
          ? {
              'location': location.id,
              'ip_type': location.ipType.name.toSnakeCase,
              if (intent != null) 'user_intent': intent.key,
            }
          : null,
    );
  }

  Future<void> logDisconnect(
    VPNLocation? location, {
    AnalyticsEvent? event,
    UserIntent? intent,
  }) async {
    await logEvent(
      AnalyticsEvent.disconnectFromVpn,
      parameters: location != null
          ? {
              'location': location.id,
              'ip_type': location.ipType.name.toSnakeCase,
              if (intent != null) 'user_intent': intent.key,
            }
          : null,
    );
  }

  Future<void> logConnectSuccess({
    required VPNLocation location,
    required Duration time,
    required bool? isRefresh,
    required ProtocolType protocol,
  }) async {
    logEvent(
      AnalyticsEvent.connectSuccess,
      parameters: {
        'location': location.id,
        'ipType': location.ipType.name.toSnakeCase,
        'time': time.inSeconds,
        'refresh_ip': isRefresh,
        'protocol': protocol.name,
      },
    );
  }

  Future<void> logConnectFailure({
    required Duration time,
    required String error,
    required String errorType,
    required ProtocolType protocol,
    int? errorCode,
    String? errorMessage,
  }) async {
    await logEvent(
      AnalyticsEvent.connectError,
      parameters: {
        'time': time.inSeconds,
        'error': error,
        'error_type': errorType,
        'error_code': ?errorCode,
        'error_message': ?errorMessage,
        'protocol': protocol.name,
      },
    );
  }

  Future<void> logAppLaunchEvent() async {
    final params = {'platform': defaultTargetPlatform.name};
    logEvent(AnalyticsEvent.appLaunch, parameters: params);
  }

  Future<void> logIpRefreshExhausted({
    required VPNLocation location,
    required int nodeCount,
    required int refreshCount,
  }) async {
    await logEvent(
      AnalyticsEvent.ipRefreshExhaustedMessageShown,
      parameters: {
        'scope': location.isCountry ? 'country' : 'city',
        'location_id': location.id,
        'location_name': location.translations['en'] ?? location.id,
        'ip_type': location.ipType.name.toSnakeCase,
        'refresh_attempt_count': refreshCount,
        'node_count': nodeCount,
      },
    );
  }

  Future<void> logRefreshIP([String? currentIP]) async {
    await logEvent(
      AnalyticsEvent.refreshIp,
      parameters: currentIP != null ? {'ip': currentIP} : null,
    );
  }

  Future<void> logMapTabViewed() => logEvent(AnalyticsEvent.mapTabViewed);

  Future<void> logLocationsTabViewed() => logEvent(AnalyticsEvent.locationsTabViewed);

  Future<void> logSettingsTabViewed() => logEvent(AnalyticsEvent.settingsTabViewed);

  Future<void> logMapSearchRedirectedToLocations({
    required bool queryEntered,
    required bool queryPreserved,
  }) => logEvent(
    AnalyticsEvent.mapSearchRedirectedToLocations,
    parameters: {'query_entered': queryEntered, 'query_preserved': queryPreserved},
  );

  Future<void> logProductsTabViewed({
    required bool redirectedToLogin,
    ProductsScreenVariant? variant,
  }) => logEvent(
    AnalyticsEvent.productsTabViewed,
    parameters: {
      'redirected_to_login': redirectedToLogin,
      if (variant != null) 'screen_variant': variant.name.toSnakeCase,
    },
  );

  Future<void> logNewsCenterViewed() => logEvent(AnalyticsEvent.newsCenterViewed);

  Future<void> logNewsCenterFilterSelected(NewsFilter filter) =>
      logEvent(AnalyticsEvent.newsCenterFilterSelected, parameters: {'filter': filter.name});

  Future<void> logNewsCenterItemOpened({required int id, required NewsCategory category}) =>
      logEvent(
        AnalyticsEvent.newsCenterItemOpened,
        parameters: {'item_id': id, 'category': category.name},
      );

  Future<void> logNewsCenterRefreshed() => logEvent(AnalyticsEvent.newsCenterRefreshed);

  Future<void> logNewsCenterRetryClicked() => logEvent(AnalyticsEvent.newsCenterRetryClicked);

  Future<void> logNewsCenterBack() => logEvent(AnalyticsEvent.newsCenterBackClicked);

  Map<String, dynamic> _favoriteIpParams(FavoriteIp favorite, int favoriteIpCount) => {
    'ip_type': favorite.ipType.analyticsName,
    'country': favorite.countryCode,
    'city': favorite.city,
    'favorite_ip_count': favoriteIpCount,
  };

  Future<void> logFavoriteIpAdd(FavoriteIp favorite, {required int favoriteIpCount}) => logEvent(
    AnalyticsEvent.favoriteIpAddClicked,
    parameters: _favoriteIpParams(favorite, favoriteIpCount),
  );

  Future<void> logFavoriteIpRemoved(
    FavoriteIp favorite, {
    required int favoriteIpCount,
    required String availabilityState,
  }) => logEvent(
    AnalyticsEvent.favoriteIpRemoved,
    parameters: {
      ..._favoriteIpParams(favorite, favoriteIpCount),
      'availability_state': availabilityState,
    },
  );

  Future<void> logFavoriteIpConnectClicked(
    FavoriteIp favorite, {
    required int favoriteIpCount,
    required String availabilityState,
  }) => logEvent(
    AnalyticsEvent.favoriteIpConnectClicked,
    parameters: {
      ..._favoriteIpParams(favorite, favoriteIpCount),
      'availability_state': availabilityState,
    },
  );

  Future<void> logFavoriteIpConnectionSucceeded(
    FavoriteIp favorite, {
    required int favoriteIpCount,
  }) => logEvent(
    AnalyticsEvent.favoriteIpConnectionSucceeded,
    parameters: _favoriteIpParams(favorite, favoriteIpCount),
  );

  /// The connect attempt failed, so the availability is reported as `unknown`
  /// (the backend does not tell us why).
  Future<void> logFavoriteIpUnknownShown(FavoriteIp favorite, {required int favoriteIpCount}) =>
      logEvent(
        AnalyticsEvent.favoriteIpUnavailableStateShown,
        parameters: {
          ..._favoriteIpParams(favorite, favoriteIpCount),
          'availability_state': 'unknown',
        },
      );

  Future<void> logFavoriteIpUnavailableShown(FavoriteIp favorite, {required int favoriteIpCount}) =>
      logEvent(
        AnalyticsEvent.favoriteIpUnavailableStateShown,
        parameters: {
          ..._favoriteIpParams(favorite, favoriteIpCount),
          'availability_state': 'unavailable',
        },
      );

  Future<void> logFavoriteIpUpgradePlanClicked() =>
      logEvent(AnalyticsEvent.favoriteIpUpgradePlanClicked);

  Future<void> logFavoriteIpUndoRemove() => logEvent(AnalyticsEvent.favoriteIpUndoRemove);

  void dispose() {
    _debouncer.dispose();
    _logStreamController.close();
    _userPropertiesStreamController.close();
  }

  Future<void> logTabChange(LocationsTab tab) async {
    await logEvent(AnalyticsEvent.locationsTabClick, parameters: {'tab': tab.name});
  }

  Future<void> logLocationsRefresh({required LocationsTab tab, required String source}) async {
    await logEvent(
      AnalyticsEvent.locationsRefreshed,
      parameters: {'ip_type': tab.name, 'source': source},
    );
  }

  Future<void> setDeviceInfo() async {}

  Future<void> logRateConnnectionClicked(RateConnectionMode mode) async {
    logEvent(AnalyticsEvent.rateConnectionClicked, parameters: {'mode': mode.name});
  }

  Future<void> logRateConnectionCancel(RateConnectionMode mode) async {
    logEvent(AnalyticsEvent.rateConnectionCancel, parameters: {'mode': mode.name});
  }

  Future<void> logPaymentSuccess({
    required String productId,
    required String price,
    required String currency,
    required int duration,
  }) async {
    logEvent(
      AnalyticsEvent.paymentVerificationSuccess,
      parameters: {
        'planType': productId,
        'price': price,
        'currency': currency,
        'duration': duration,
      },
    );
    final event = switch (duration) {
      1 => AnalyticsEvent.paymentSuccess1m,
      6 => AnalyticsEvent.paymentSuccess6m,
      12 => AnalyticsEvent.paymentSuccess1y,
      _ => null,
    };
    if (event != null) {
      logEvent(
        event,
        parameters: {
          'planType': productId,
          'price': price,
          'currency': currency,
          'duration': duration,
        },
      );
    }
  }

  Future<void> logSubscriptionCancellationSurvey({
    required Set<String> reasons,
    String? feedback,
  }) async {
    await logEvent(
      AnalyticsEvent.subscriptionCancellationSurvey,
      parameters: {'reasons': reasons.join(','), 'feedback': ?feedback},
    );
  }

  Future<void> logMapScroll({MapCamera? from, MapCamera? to}) async {
    _debouncer.debounce(
      () => logEvent(
        AnalyticsEvent.mapScroll,
        parameters: {
          ...?from?.toMap().map((key, value) => MapEntry('from_$key', value)),
          ...?to?.toMap().map((key, value) => MapEntry('to_$key', value)),
        },
      ),
      const Duration(milliseconds: 800),
    );
  }

  Future<void> logMapLocationClick(String id, LatLng point) async {
    await logEvent(
      AnalyticsEvent.mapPointClick,
      parameters: {'location': id, 'point': point.toShortString()},
    );
  }

  Future<void> logSubscriptionUpgradeBannerClick() async {
    await logEvent(AnalyticsEvent.subUpgradeBannerClick);
  }

  Future<void> logSubscriptionUpgradePopupShow() async {
    await logEvent(AnalyticsEvent.subUpgradePopupShow);
  }

  Future<void> logSubscriptionUpgradePopupClose() async {
    await logEvent(AnalyticsEvent.subUpgradePopupClose);
  }

  Future<void> logSubscriptionUpgradePopupConfirm() async {
    await logEvent(AnalyticsEvent.subUpgradePopupConfirm);
  }

  Future<void> logSubscriptionUpgradeInfoClick(String url) async {
    await logEvent(AnalyticsEvent.subUpgradeInfoClick, parameters: {'url': url});
  }

  Future<void> logPushNotificationsPermissionsChanged({required bool permissionsGranted}) async {
    await logEvent(
      permissionsGranted
          ? AnalyticsEvent.pushPermissionGranted
          : AnalyticsEvent.pushPermissionDenied,
      parameters: {'permission': permissionsGranted.toString()},
    );
    await setUserProperty(
      AnalyticsUserProperty.fromEnum(
        name: AnalyticsUserPropName.pnPermissionStatus,
        value: permissionsGranted.toString(),
      ),
    );
  }

  /// [errorCategory] is a coarse bucket — never a token, key or response body.
  Future<void> logPushDeviceRegistrationFailed({required String errorCategory, int? status}) async {
    await logEvent(
      AnalyticsEvent.pushDeviceRegistrationFailed,
      parameters: {'error_category': errorCategory, 'status': ?status?.toString()},
    );
  }

  Future<void> logPushDeviceDeleteFailed({required String errorCategory, int? status}) async {
    await logEvent(
      AnalyticsEvent.pushDeviceDeleteFailed,
      parameters: {'error_category': errorCategory, 'status': ?status?.toString()},
    );
  }

  /// Attribute merges drive Notifier campaign segmentation, so a persistent
  /// failure silently mistargets campaigns rather than breaking anything
  /// visible.
  Future<void> logPushAttributesMergeFailed({required String errorCategory, int? status}) async {
    await logEvent(
      AnalyticsEvent.pushAttributesMergeFailed,
      parameters: {'error_category': errorCategory, 'status': ?status?.toString()},
    );
  }

  /// Delivery/open reporting feeds Notifier's campaign metrics; a failure here
  /// shows up as under-reported engagement, not as a broken notification.
  Future<void> logPushEventReportFailed({
    required String errorCategory,
    required String eventType,
    int? status,
  }) async {
    await logEvent(
      AnalyticsEvent.pushEventReportFailed,
      parameters: {
        'error_category': errorCategory,
        'event_type': eventType,
        'status': ?status?.toString(),
      },
    );
  }

  Future<void> logTunnelPermissionDialogShown() async {
    await logEvent(AnalyticsEvent.tunnelPermissionDialogShown);
  }

  Future<void> logTunnelPermissionDecision({required bool accepted}) async {
    await logEvent(
      accepted ? AnalyticsEvent.tunnelPermissionAccepted : AnalyticsEvent.tunnelPermissionDeclined,
    );
  }

  Future<void> logTunnelSetupSucceeded({required String trigger}) async {
    await logEvent(AnalyticsEvent.tunnelSetupSucceeded, parameters: {'trigger': trigger});
  }

  Future<void> logTunnelSetupFailed({required String reason, required String trigger}) async {
    await logEvent(
      AnalyticsEvent.tunnelSetupFailed,
      parameters: {'reason': reason, 'trigger': trigger},
    );
  }

  /// [fetchTime] is the first config fetch; [exposedTime] is how long the tunnel was down.
  Future<void> logTunnelSwitch({
    required TunnelSwitchPath path,
    required TunnelSwitchReason? reason,
    required bool success,
    required Duration fetchTime,
    required Duration exposedTime,
    required bool isRefresh,
    required bool restored,
    required ProtocolType protocol,
  }) async {
    await logEvent(
      AnalyticsEvent.tunnelSwitch,
      parameters: {
        'path': path.name.toSnakeCase,
        'reason': ?reason?.name.toSnakeCase,
        'success': success,
        'fetch_ms': fetchTime.inMilliseconds,
        'exposed_ms': exposedTime.inMilliseconds,
        'refresh_ip': isRefresh,
        'restored': restored,
        'protocol': protocol.name,
      },
    );
  }

  Future<void> logDeviceLimitDialogShown() async {
    await logEvent(AnalyticsEvent.deviceLimitDialogShown);
  }

  Future<void> logDeviceLimitDashboardClicked() async {
    await logEvent(AnalyticsEvent.deviceLimitDashboardClicked);
  }

  Future<void> logDeviceLimitDismissed() async {
    await logEvent(AnalyticsEvent.deviceLimitDismissed);
  }

  Future<void> logMarketingConsentPromptShown() async {
    await logEvent(AnalyticsEvent.marketingConsentPromptShown);
  }

  Future<void> logTermsAcceptancePromptShown() async {
    await logEvent(AnalyticsEvent.termsAcceptancePromptShown);
  }

  Future<void> logTermsAcceptanceTermsOpened() async {
    await logEvent(AnalyticsEvent.termsAcceptanceTermsOpened);
  }

  Future<void> logTermsAcceptanceClicked() async {
    await logEvent(AnalyticsEvent.termsAcceptanceClicked);
  }

  Future<void> logTermsAcceptanceSuccess() async {
    await logEvent(AnalyticsEvent.termsAcceptanceSuccess);
  }

  Future<void> logTermsAcceptanceError(String reason) async {
    await logEvent(AnalyticsEvent.termsAcceptanceError, parameters: {'reason': reason});
  }

  Future<void> logPushNotificationsPromptShown() async {
    await logEvent(AnalyticsEvent.pushNotificationsPromptShown);
  }

  Future<void> logPushNotificationsPromptDecision({required bool accepted}) async {
    await logEvent(
      accepted
          ? AnalyticsEvent.pushNotificationsPromptAccepted
          : AnalyticsEvent.pushNotificationsPromptDeclined,
    );
  }

  Future<void> logMarketingConsentMarked({required bool accepted}) async {
    await logEvent(
      accepted
          ? AnalyticsEvent.marketingConsentMarkedAccepted
          : AnalyticsEvent.marketingConsentMarkedDeclined,
    );
  }

  Future<void> logCancellationConfirmViewed() async {
    await logEvent(AnalyticsEvent.cancellationConfirmViewed);
  }

  Future<void> logCancellationStarted({required String entrypoint}) async {
    await logEvent(AnalyticsEvent.cancellationStarted, parameters: {'entrypoint': entrypoint});
  }

  Future<void> logCancellationReasonSubmitted({
    required Set<String> reasons,
    String? feedback,
  }) async {
    final trimmed = feedback?.trim();
    await logEvent(
      AnalyticsEvent.cancellationReasonSubmitted,
      parameters: {
        'reason': reasons.join(','),
        'has_free_text': trimmed != null && trimmed.isNotEmpty,
      },
    );
  }

  Future<void> logCancellationReasonSkipped() async {
    await logEvent(AnalyticsEvent.cancellationReasonSkipped);
  }

  Future<void> logCancellationPauseOfferViewed() async {
    await logEvent(AnalyticsEvent.cancellationPauseOfferViewed);
  }

  Future<void> logCancellationPauseAccepted({
    required String pauseDuration,
    required String subscriptionId,
    String? pauseEndDate,
    String? billingResumeDate,
  }) async {
    await logEvent(
      AnalyticsEvent.cancellationPauseAccepted,
      parameters: {
        'pause_duration': pauseDuration,
        'subscription_id': subscriptionId,
        'pause_end_date': ?pauseEndDate,
        'billing_resume_date': ?billingResumeDate,
      },
    );
  }

  Future<void> logCancellationPauseDeclined({required String subscriptionId}) async {
    await logEvent(
      AnalyticsEvent.cancellationPauseDeclined,
      parameters: {'subscription_id': subscriptionId},
    );
  }

  Future<void> logSubscriptionCancellationPauseDuration({required int months}) async {
    await logEvent(AnalyticsEvent.cancellationPausePeriod, parameters: {'months': months});
  }

  Future<void> logCancellationPauseFailed({
    required String subscriptionId,
    required String pauseDuration,
    required String failureReason,
  }) async {
    await logEvent(
      AnalyticsEvent.cancellationPauseFailed,
      parameters: {
        'subscription_id': subscriptionId,
        'pause_duration': pauseDuration,
        'failure_reason': failureReason,
      },
    );
  }

  Future<void> logCancellationDashboardOpened({
    required String source,
    required String subscriptionId,
    required bool pauseOfferShown,
  }) async {
    await logEvent(
      AnalyticsEvent.cancellationDashboardOpened,
      parameters: {
        'source': source,
        'subscription_id': subscriptionId,
        'pause_offer_shown': pauseOfferShown,
      },
    );
  }

  Future<void> logCancellationRedirectFailed({
    required String subscriptionId,
    required String failureReason,
  }) async {
    await logEvent(
      AnalyticsEvent.cancellationRedirectFailed,
      parameters: {'subscription_id': subscriptionId, 'failure_reason': failureReason},
    );
  }

  Future<void> logStoreSubscriptionManageClicked({
    required String store,
    required String subscriptionId,
  }) async {
    await logEvent(
      AnalyticsEvent.storeSubscriptionManageClicked,
      parameters: {'store': store, 'subscription_id': subscriptionId},
    );
  }

  Future<void> logSubscriptionResumeStarted({
    required String subscriptionId,
    String? pauseEndDate,
  }) async {
    await logEvent(
      AnalyticsEvent.subscriptionResumeStarted,
      parameters: {'subscription_id': subscriptionId, 'pause_end_date': ?pauseEndDate},
    );
  }

  Future<void> logSubscriptionResumeCompleted({
    required String subscriptionId,
    required String subscriptionStatusBefore,
    required String subscriptionStatusAfter,
    String? billingResumeDate,
  }) async {
    await logEvent(
      AnalyticsEvent.subscriptionResumeCompleted,
      parameters: {
        'subscription_id': subscriptionId,
        'subscription_status_before': subscriptionStatusBefore,
        'subscription_status_after': subscriptionStatusAfter,
        'billing_resume_date': ?billingResumeDate,
      },
    );
  }

  Future<void> logSubscriptionResumeFailed({
    required String subscriptionId,
    required String failureReason,
  }) async {
    await logEvent(
      AnalyticsEvent.subscriptionResumeFailed,
      parameters: {'subscription_id': subscriptionId, 'failure_reason': failureReason},
    );
  }

  Stream<AnalyticsLogEntry> watchLogs() => _logStreamController.stream;
  Stream<AnalyticsUserProperty> watchUserProperties() => _userPropertiesStreamController.stream;
}

class AnalyticsLogEntry {
  const AnalyticsLogEntry({
    required this.message,
    required this.type,
    required this.timestamp,
    this.params,
  });

  final String message;
  final AnalyticsLogType type;
  final Map<String, Object?>? params;
  final DateTime timestamp;
}

enum AnalyticsLogType { event, screenView, message, error }
