import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/extensions/map_extensions.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/stores/analytics/analytics_store.dart';

class _FakeAnalyticsStore with AnalyticsStore {
  final List<GrantType> loginCalls = [];
  final List<String> userIdCalls = [];

  @override
  List<NavigatorObserver> navigationObservers() => [];

  @override
  Future<void> setUserId(String id) async => userIdCalls.add(id);

  @override
  Future<void> setLogin([GrantType loginMethod = GrantType.email]) async =>
      loginCalls.add(loginMethod);

  @override
  Future<void> setConsents() async {}

  /// `ga4Parameters` is protected, so it is reached through the mixin here.
  Map<String, String>? shapeParams(Map<String, dynamic>? parameters) => ga4Parameters(parameters);
}

void main() {
  late _FakeAnalyticsStore store;

  setUp(() {
    store = _FakeAnalyticsStore();
  });

  tearDown(() {
    store.dispose();
  });

  Future<AnalyticsLogEntry> nextLog() => store.watchLogs().first;
  Future<AnalyticsUserProperty> nextProperty() => store.watchUserProperties().first;

  group('logEvent', () {
    test('emits an event entry with formatted name and parameters', () async {
      final entry = nextLog();
      await store.logEvent(AnalyticsEvent.appLaunch, parameters: {'platform': 'ios'});

      final log = await entry;
      expect(log.type, AnalyticsLogType.event);
      expect(log.message, AnalyticsEvent.appLaunch.formattedName);
      expect(log.params, {'platform': 'ios'});
    });
  });

  group('logError', () {
    test('emits an error entry with fatal flag', () async {
      final entry = nextLog();
      await store.logError(err: 'boom', fatal: true);

      final log = await entry;
      expect(log.type, AnalyticsLogType.error);
      expect(log.message, 'boom');
      expect(log.params, {'fatal': true});
    });

    test('defaults fatal to false', () async {
      final entry = nextLog();
      await store.logError(err: Exception('e'));

      final log = await entry;
      expect(log.params, {'fatal': false});
    });
  });

  group('setUserProperty', () {
    test('emits to user-properties stream', () async {
      final next = nextProperty();
      final prop = AnalyticsUserProperty.fromEnum(
        name: AnalyticsUserPropName.planId,
        value: 'plan-1',
      );
      await store.setUserProperty(prop);

      expect(await next, prop);
    });
  });

  group('logMessage / logScreenViewed', () {
    test('logMessage emits message-typed entry', () async {
      final entry = nextLog();
      await store.logMessage('hello');

      final log = await entry;
      expect(log.type, AnalyticsLogType.message);
      expect(log.message, 'hello');
    });

    test('logScreenViewed emits screenView-typed entry', () async {
      final entry = nextLog();
      await store.logScreenViewed('Home');

      final log = await entry;
      expect(log.type, AnalyticsLogType.screenView);
      expect(log.message, 'Home');
    });
  });

  group('parameter-laden helpers', () {
    test('logSearchEvent embeds search_term', () async {
      final entry = nextLog();
      await store.setSearchEvent('us');

      final log = await entry;
      expect(log.message, AnalyticsEvent.search.formattedName);
      expect(log.params, {'search_term': 'us'});
    });

    test('logThemeChange embeds themeMode', () async {
      final entry = nextLog();
      await store.logThemeChange('dark');

      expect((await entry).params, {'themeMode': 'dark'});
    });

    test('logLanguageChange embeds language', () async {
      final entry = nextLog();
      await store.logLanguageChange('en');

      expect((await entry).params, {'language': 'en'});
    });

    test('logBannerClose / logBannerClick embed banner name', () async {
      final close = nextLog();
      await store.logBannerClose(BannerType.datacenter);
      expect((await close).params, {'banner': BannerType.datacenter.name});

      final click = store.watchLogs().skip(1).first;
      await store.logBannerClick(BannerType.datacenter);
      expect((await click).params, {'banner': BannerType.datacenter.name});
    });

    test('logTabChange embeds tab name', () async {
      final entry = nextLog();
      await store.logTabChange(LocationsTab.favorite);

      expect((await entry).params, {'tab': 'favorite'});
    });

    test('logRefreshIP embeds ip when provided', () async {
      final entry = nextLog();
      await store.logRefreshIP('1.2.3.4');

      expect((await entry).params, {'ip': '1.2.3.4'});
    });

    test('logRefreshIP omits parameters when ip is null', () async {
      final entry = nextLog();
      await store.logRefreshIP();

      expect((await entry).params, isNull);
    });

    test('logMapLocationClick embeds location id and short coordinate', () async {
      final entry = nextLog();
      const point = LatLng(1.234, 5.678);
      await store.logMapLocationClick('paris', point);

      final params = (await entry).params!;
      expect(params['location'], 'paris');
      expect(params['point'], point.toShortString());
    });
  });

  group('connect / disconnect', () {
    const location = VPNLocation(
      id: 'us-1',
      ipType: IPType.residential,
      translations: {},
      countryCode: 'US',
    );

    test('logConnect with a location embeds location + ip_type', () async {
      final entry = nextLog();
      await store.logConnect(location, source: ConnectSource.locationsList);

      final params = (await entry).params!;
      expect(params['location'], 'us-1');
      expect(params['ip_type'], 'residential');
      expect(params.containsKey('user_intent'), isFalse);
    });

    test('logConnect with intent adds user_intent', () async {
      final entry = nextLog();
      await store.logConnect(
        location,
        source: ConnectSource.connectButton,
        intent: UserIntent.streaming,
      );

      expect((await entry).params!['user_intent'], UserIntent.streaming.key);
    });

    test('logConnect says where the connect started', () async {
      final entry = nextLog();
      await store.logConnect(location, source: ConnectSource.recents);

      expect((await entry).params!['connect_source'], 'recents');
    });

    test('logConnect keeps the source and intent of a connect without a location', () async {
      final entry = nextLog();
      await store.logConnect(
        null,
        source: ConnectSource.specialtyServer,
        intent: UserIntent.streaming,
      );

      expect((await entry).params, {
        'connect_source': 'specialty_server',
        'user_intent': 'streaming',
      });
    });

    test('logDisconnect keeps the intent when there is no location', () async {
      final entry = nextLog();
      await store.logDisconnect(null, intent: UserIntent.streaming);

      expect((await entry).params, {'user_intent': 'streaming'});
    });

    test('logDisconnect with nothing to say emits no parameters', () async {
      final entry = nextLog();
      await store.logDisconnect(null);

      expect((await entry).params, isNull);
    });

    test('logConnectSuccess carries the source and intent', () async {
      final entry = nextLog();
      await store.logConnectSuccess(
        location: location,
        time: const Duration(seconds: 2),
        isRefresh: false,
        protocol: ProtocolType.wireguard,
        source: ConnectSource.specialtyServer,
        intent: UserIntent.p2p,
      );

      expect((await entry).params, {
        'location': 'us-1',
        'ipType': 'residential',
        'time': 2,
        'refresh_ip': false,
        'protocol': 'wireguard',
        'connect_source': 'specialty_server',
        'user_intent': 'p2p',
      });
    });

    test('logConnectFailure carries the source and intent', () async {
      final entry = nextLog();
      await store.logConnectFailure(
        time: const Duration(seconds: 2),
        error: 'boom',
        errorType: 'Exception',
        protocol: ProtocolType.wireguard,
        source: ConnectSource.specialtyServer,
        intent: UserIntent.p2p,
      );

      expect((await entry).params, {
        'time': 2,
        'error': 'boom',
        'error_type': 'Exception',
        'protocol': 'wireguard',
        'connect_source': 'specialty_server',
        'user_intent': 'p2p',
      });
    });

    test('the outcome events leave out a source and intent they were not given', () async {
      await store.logConnectSuccess(
        location: location,
        time: Duration.zero,
        isRefresh: false,
        protocol: ProtocolType.wireguard,
      );
      await store.logConnectFailure(
        time: Duration.zero,
        error: 'boom',
        errorType: 'Exception',
        protocol: ProtocolType.wireguard,
      );

      final logs = await store.watchLogs().take(2).toList();
      for (final log in logs) {
        expect(log.params!.keys, isNot(contains('connect_source')));
        expect(log.params!.keys, isNot(contains('user_intent')));
      }
    });

    test('the source names stay as GA4 knows them', () {
      expect(ConnectSource.values.map((it) => it.analyticsName), [
        'recents',
        'locations_list',
        'specialty_server',
        'favorite_ips',
        'map',
        'connect_button',
        'banner',
        'ip_refresh',
        'protocol_switch',
      ]);
    });

    test('logDisconnect mirrors logConnect parameters', () async {
      final entry = nextLog();
      await store.logDisconnect(location);

      expect((await entry).message, AnalyticsEvent.disconnectFromVpn.formattedName);
      expect((await entry).params!['location'], 'us-1');
    });
  });

  group('logPaymentSuccess', () {
    test('emits both verification-success and 1m bucket for duration=1', () async {
      final logs = <AnalyticsLogEntry>[];
      final sub = store.watchLogs().listen(logs.add);

      await store.logPaymentSuccess(productId: 'p', price: '9.99', currency: 'USD', duration: 1);
      await Future.delayed(Duration.zero);

      expect(logs.length, 2);
      expect(logs[0].message, AnalyticsEvent.paymentVerificationSuccess.formattedName);
      expect(logs[1].message, AnalyticsEvent.paymentSuccess1m.formattedName);
      await sub.cancel();
    });

    test('emits 6m bucket for duration=6', () async {
      final logs = <AnalyticsLogEntry>[];
      final sub = store.watchLogs().listen(logs.add);

      await store.logPaymentSuccess(productId: 'p', price: '9', currency: 'USD', duration: 6);
      await Future.delayed(Duration.zero);

      expect(logs[1].message, AnalyticsEvent.paymentSuccess6m.formattedName);
      await sub.cancel();
    });

    test('emits 1y bucket for duration=12', () async {
      final logs = <AnalyticsLogEntry>[];
      final sub = store.watchLogs().listen(logs.add);

      await store.logPaymentSuccess(productId: 'p', price: '9', currency: 'USD', duration: 12);
      await Future.delayed(Duration.zero);

      expect(logs[1].message, AnalyticsEvent.paymentSuccess1y.formattedName);
      await sub.cancel();
    });

    test('emits only the verification event for an unknown duration', () async {
      final logs = <AnalyticsLogEntry>[];
      final sub = store.watchLogs().listen(logs.add);

      await store.logPaymentSuccess(productId: 'p', price: '9', currency: 'USD', duration: 3);
      await Future.delayed(Duration.zero);

      expect(logs.length, 1);
      expect(logs.single.message, AnalyticsEvent.paymentVerificationSuccess.formattedName);
      await sub.cancel();
    });
  });

  group('logSubscriptionCancellationSurvey', () {
    test('joins reasons with comma and includes feedback', () async {
      final entry = nextLog();
      await store.logSubscriptionCancellationSurvey(
        reasons: {'price', 'speed'},
        feedback: 'too pricey',
      );

      final params = (await entry).params!;
      expect((params['reasons']! as String).split(',').toSet(), {'price', 'speed'});
      expect(params['feedback'], 'too pricey');
    });

    test('omits feedback when null', () async {
      final entry = nextLog();
      await store.logSubscriptionCancellationSurvey(reasons: {'price'});

      expect((await entry).params!.containsKey('feedback'), isFalse);
    });
  });

  group('cancellation flow analytics', () {
    test('logCancellationReasonSubmitted sends reason and has_free_text', () async {
      final entry = nextLog();
      await store.logCancellationReasonSubmitted(
        reasons: {'price', 'speed'},
        feedback: 'too pricey',
      );

      final log = await entry;
      expect(log.message, AnalyticsEvent.cancellationReasonSubmitted.formattedName);
      expect((log.params!['reason']! as String).split(',').toSet(), {'price', 'speed'});
      expect(log.params!['has_free_text'], isTrue);
    });

    test('logCancellationReasonSubmitted sets has_free_text false when empty', () async {
      final entry = nextLog();
      await store.logCancellationReasonSubmitted(reasons: {'price'});

      final log = await entry;
      expect(log.params!['has_free_text'], isFalse);
    });

    test('logCancellationStarted includes entrypoint', () async {
      final entry = nextLog();
      await store.logCancellationStarted(entrypoint: 'account');

      final log = await entry;
      expect(log.message, AnalyticsEvent.cancellationStarted.formattedName);
      expect(log.params!['entrypoint'], 'account');
    });

    test('logCancellationReasonSkipped emits event with no params', () async {
      final entry = nextLog();
      await store.logCancellationReasonSkipped();

      final log = await entry;
      expect(log.message, AnalyticsEvent.cancellationReasonSkipped.formattedName);
    });
  });

  group('tunnel permission analytics', () {
    test('logTunnelPermissionDialogShown emits the shown event', () async {
      final entry = nextLog();
      await store.logTunnelPermissionDialogShown();

      expect((await entry).message, AnalyticsEvent.tunnelPermissionDialogShown.formattedName);
    });

    test('logTunnelPermissionDecision accepted → accepted event', () async {
      final entry = nextLog();
      await store.logTunnelPermissionDecision(accepted: true);

      expect((await entry).message, AnalyticsEvent.tunnelPermissionAccepted.formattedName);
    });

    test('logTunnelPermissionDecision declined → declined event', () async {
      final entry = nextLog();
      await store.logTunnelPermissionDecision(accepted: false);

      expect((await entry).message, AnalyticsEvent.tunnelPermissionDeclined.formattedName);
    });

    test('logTunnelSetupSucceeded carries the trigger', () async {
      final entry = nextLog();
      await store.logTunnelSetupSucceeded(trigger: 'permission_flow');

      final log = await entry;
      expect(log.message, AnalyticsEvent.tunnelSetupSucceeded.formattedName);
      expect(log.params, {'trigger': 'permission_flow'});
    });

    test('logTunnelSetupFailed carries the reason and the trigger', () async {
      final entry = nextLog();
      await store.logTunnelSetupFailed(reason: 'tunnel_permission_required', trigger: 'auto');

      final log = await entry;
      expect(log.message, AnalyticsEvent.tunnelSetupFailed.formattedName);
      expect(log.params, {'reason': 'tunnel_permission_required', 'trigger': 'auto'});
    });
  });

  group('tunnel switch analytics', () {
    test('logTunnelSwitch carries the path, the outcome and the timings', () async {
      final entry = nextLog();
      await store.logTunnelSwitch(
        path: TunnelSwitchPath.reconnected,
        reason: TunnelSwitchReason.configChanged,
        success: true,
        fetchTime: const Duration(milliseconds: 420),
        exposedTime: const Duration(milliseconds: 950),
        isRefresh: false,
        restored: true,
        protocol: ProtocolType.wireguard,
      );

      final log = await entry;
      expect(log.message, AnalyticsEvent.tunnelSwitch.formattedName);
      expect(log.params, {
        'path': 'reconnected',
        'reason': 'config_changed',
        'success': true,
        'fetch_ms': 420,
        'exposed_ms': 950,
        'refresh_ip': false,
        'restored': true,
        'protocol': 'wireguard',
      });
    });

    test('logTunnelSwitch leaves the reason out when there is none', () async {
      final entry = nextLog();
      await store.logTunnelSwitch(
        path: TunnelSwitchPath.teardownFirst,
        reason: null,
        success: true,
        fetchTime: Duration.zero,
        exposedTime: Duration.zero,
        isRefresh: true,
        restored: false,
        protocol: ProtocolType.vless,
      );

      final log = await entry;
      expect(log.params?['path'], 'teardown_first');
      expect(log.params?.containsKey('reason'), isFalse);
    });
  });

  group('device limit analytics', () {
    test('logDeviceLimitDialogShown emits the shown event', () async {
      final entry = nextLog();
      await store.logDeviceLimitDialogShown();

      expect((await entry).message, AnalyticsEvent.deviceLimitDialogShown.formattedName);
    });

    test('logDeviceLimitDashboardClicked emits the click event', () async {
      final entry = nextLog();
      await store.logDeviceLimitDashboardClicked();

      expect((await entry).message, AnalyticsEvent.deviceLimitDashboardClicked.formattedName);
    });

    test('logDeviceLimitDismissed emits the dismiss event', () async {
      final entry = nextLog();
      await store.logDeviceLimitDismissed();

      expect((await entry).message, AnalyticsEvent.deviceLimitDismissed.formattedName);
    });
  });

  group('logPushNotificationsPromptDecision', () {
    test('accepted → accepted event', () async {
      final entry = nextLog();
      await store.logPushNotificationsPromptDecision(accepted: true);

      expect((await entry).message, AnalyticsEvent.pushNotificationsPromptAccepted.formattedName);
    });

    test('declined → declined event', () async {
      final entry = nextLog();
      await store.logPushNotificationsPromptDecision(accepted: false);

      expect((await entry).message, AnalyticsEvent.pushNotificationsPromptDeclined.formattedName);
    });
  });

  group('terms acceptance prompt', () {
    test('shown uses the ticket name', () async {
      final entry = nextLog();
      await store.logTermsAcceptancePromptShown();
      expect((await entry).message, 'terms_acceptance_prompt_shown');
    });

    test('terms opened uses the ticket name', () async {
      final entry = nextLog();
      await store.logTermsAcceptanceTermsOpened();
      expect((await entry).message, 'terms_acceptance_terms_opened');
    });

    test('clicked uses the ticket name', () async {
      final entry = nextLog();
      await store.logTermsAcceptanceClicked();
      expect((await entry).message, 'terms_acceptance_clicked');
    });

    test('success uses the ticket name', () async {
      final entry = nextLog();
      await store.logTermsAcceptanceSuccess();
      expect((await entry).message, 'terms_acceptance_success');
    });

    test('error includes the failure reason', () async {
      final entry = nextLog();
      await store.logTermsAcceptanceError('saving');

      final log = await entry;
      expect(log.message, 'terms_acceptance_error');
      expect(log.params, {'reason': 'saving'});
    });
  });

  group('logMarketingConsentPromptShown', () {
    test('emits the prompt shown event', () async {
      final entry = nextLog();
      await store.logMarketingConsentPromptShown();

      expect((await entry).message, AnalyticsEvent.marketingConsentPromptShown.formattedName);
    });
  });

  group('logPushNotificationsPromptShown', () {
    test('emits prompt shown event with no params', () async {
      final entry = nextLog();
      await store.logPushNotificationsPromptShown();

      final log = await entry;
      expect(log.message, AnalyticsEvent.pushNotificationsPromptShown.formattedName);
      expect(log.params, isNull);
    });
  });

  group('logMarketingConsentMarked', () {
    test('accepted → accepted event', () async {
      final entry = nextLog();
      await store.logMarketingConsentMarked(accepted: true);

      final log = await entry;
      expect(log.message, AnalyticsEvent.marketingConsentMarkedAccepted.formattedName);
    });

    test('declined → declined event', () async {
      final entry = nextLog();
      await store.logMarketingConsentMarked(accepted: false);

      final log = await entry;
      expect(log.message, AnalyticsEvent.marketingConsentMarkedDeclined.formattedName);
    });
  });

  group('logPushNotificationsPermissionsChanged', () {
    test('granted → granted event + property', () async {
      final logFuture = nextLog();
      final propFuture = nextProperty();

      await store.logPushNotificationsPermissionsChanged(permissionsGranted: true);

      final log = await logFuture;
      expect(log.message, AnalyticsEvent.pushPermissionGranted.formattedName);
      expect(log.params, {'permission': 'true'});

      final prop = await propFuture;
      expect(prop.value, 'true');
    });

    test('denied → denied event + property', () async {
      final logFuture = nextLog();
      final propFuture = nextProperty();

      await store.logPushNotificationsPermissionsChanged(permissionsGranted: false);

      final log = await logFuture;
      expect(log.message, AnalyticsEvent.pushPermissionDenied.formattedName);
      expect((await propFuture).value, 'false');
    });
  });

  group('logIpRefreshExhausted', () {
    test('emits exhausted event with location/type/counts for a country', () async {
      final entry = nextLog();
      await store.logIpRefreshExhausted(
        location: const VPNLocation(
          id: 'us',
          countryCode: 'us',
          ipType: IPType.datacenter,
          translations: {'en': 'United States'},
        ),
        nodeCount: 11,
        refreshCount: 10,
      );

      final log = await entry;
      expect(log.message, AnalyticsEvent.ipRefreshExhaustedMessageShown.formattedName);
      expect(log.params, {
        'scope': 'country',
        'location_id': 'us',
        'location_name': 'United States',
        'ip_type': 'datacenter',
        'refresh_attempt_count': 10,
        'node_count': 11,
      });
    });

    test('uses city scope and residential ip_type for a city', () async {
      final entry = nextLog();
      await store.logIpRefreshExhausted(
        location: const VPNLocation(
          id: 'new-york',
          countryCode: 'us',
          ipType: IPType.residential,
          translations: {},
        ),
        nodeCount: 5,
        refreshCount: 4,
      );

      final log = await entry;
      expect(log.params?['scope'], 'city');
      expect(log.params?['location_name'], 'new-york');
      expect(log.params?['ip_type'], 'residential');
    });
  });

  group('streams', () {
    test('replays previous events to late subscribers', () async {
      await store.logEvent(AnalyticsEvent.appLaunch);
      // ReplayStreamController replays buffered values to a new listener.
      expect(await store.watchLogs().first, isA<AnalyticsLogEntry>());
    });
  });

  group('tab navigation events', () {
    test('logMapTabViewed emits the event with no parameters', () async {
      final entry = nextLog();
      await store.logMapTabViewed();
      final log = await entry;
      expect(log.message, AnalyticsEvent.mapTabViewed.formattedName);
      expect(log.params, isNull);
    });

    test('logLocationsTabViewed emits the event with no parameters', () async {
      final entry = nextLog();
      await store.logLocationsTabViewed();
      final log = await entry;
      expect(log.message, AnalyticsEvent.locationsTabViewed.formattedName);
      expect(log.params, isNull);
    });

    test('logSettingsTabViewed emits the event with no parameters', () async {
      final entry = nextLog();
      await store.logSettingsTabViewed();
      final log = await entry;
      expect(log.message, AnalyticsEvent.settingsTabViewed.formattedName);
      expect(log.params, isNull);
    });

    test('logMapSearchRedirectedToLocations emits query flags', () async {
      final entry = nextLog();
      await store.logMapSearchRedirectedToLocations(queryEntered: true, queryPreserved: true);
      final log = await entry;
      expect(log.message, AnalyticsEvent.mapSearchRedirectedToLocations.formattedName);
      expect(log.params, {'query_entered': true, 'query_preserved': true});
    });

    test(
      'logProductsTabViewed on successful open emits variant + redirected_to_login=false',
      () async {
        final entry = nextLog();
        await store.logProductsTabViewed(
          redirectedToLogin: false,
          variant: ProductsScreenVariant.defaultUpgrade,
        );
        final log = await entry;
        expect(log.message, AnalyticsEvent.productsTabViewed.formattedName);
        expect(log.params, {'redirected_to_login': false, 'screen_variant': 'default_upgrade'});
      },
    );

    test('logProductsTabViewed on redirect omits screen_variant', () async {
      final entry = nextLog();
      await store.logProductsTabViewed(redirectedToLogin: true);
      final log = await entry;
      expect(log.message, AnalyticsEvent.productsTabViewed.formattedName);
      expect(log.params, {'redirected_to_login': true});
    });
  });
  group('GA4 parameters', () {
    // Desktop reports through the Measurement Protocol, which keeps JSON
    // types, so the same field used to arrive as both `true` and `1`.
    test('are stringified and truncated so every sink sends one shape', () {
      final params = store.shapeParams({'connected': true, 'count': 2, 'name': 'x' * 150});

      expect(params!['connected'], 'true');
      expect(params['count'], '2');
      expect(params['name']!.length, 100);
    });

    test('a null map stays null rather than becoming an empty one', () {
      expect(store.shapeParams(null), isNull);
    });
  });
}
