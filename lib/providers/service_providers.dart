import 'dart:io';

import 'package:app_links/app_links.dart';
import 'package:configcat_client/configcat_client.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/extensions/extensions.dart';
import 'package:mysterium_vpn/common/interceptors/api_errors.dart';
import 'package:mysterium_vpn/common/interceptors/api_failure_event.dart';
import 'package:mysterium_vpn/common/interceptors/connection_errors.dart';
import 'package:mysterium_vpn/common/interceptors/refresh_token.dart';
import 'package:mysterium_vpn/common/interceptors/retry_request.dart';
import 'package:mysterium_vpn/common/interceptors/test_flags_interceptor.dart';
import 'package:mysterium_vpn/common/interceptors/transport_errors.dart';
import 'package:mysterium_vpn/common/utils/utils.dart';
import 'package:mysterium_vpn/debug/network_logger/dio_network_logger_interceptor.dart';
import 'package:mysterium_vpn/env.dart';
import 'package:mysterium_vpn/gen/assets.gen.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/repositories/repositories.dart';
import 'package:mysterium_vpn/services/data/storage.dart';
import 'package:mysterium_vpn/services/discovery/discovery_adapter.dart';
import 'package:mysterium_vpn/services/discovery/domain_discovery.dart';
import 'package:mysterium_vpn/services/services.dart';
import 'package:openvpn_dart/openvpn_dart.dart';
import 'package:talker/talker.dart';
import 'package:talker_dio_logger/talker_dio_logger.dart';
import 'package:vless_dart/vless_dart.dart';
import 'package:vpn_api/vpn_api.dart';
import 'package:wireguard_dart/wireguard_dart.dart';

/// Local storage. Each is created once here and initialized by AppInitializer
/// before the first frame; `LocalDBService` additionally requires the static
/// `LocalDBService.initialize()` to have run.
final sharedPreferenceServicePOD = Provider<SharedPreferenceService>(
  (ref) => SharedPreferenceService(),
);

final domainDiscoveryPOD = Provider<DomainDiscovery>((ref) {
  final prefs = ref.watch(sharedPreferenceServicePOD);
  final discovery = DomainDiscovery(
    logger: ref.watch(loggerPOD),
    read: prefs.getString,
    write: prefs.setString,
    bundled: () => rootBundle.loadString(Asset.data.domainDiscovery),
    // read, not watch: an invalidated store must not tear down the API client.
    tuning: () => ref.read(remoteConfigStorePOD).domainDiscoveryConfig,
    online: isOnline,
    report: (event, parameters) =>
        ref.read(analyticsStorePOD).logEvent(event, parameters: parameters).ignore(),
    apiHosts: {Uri.parse(Env.baseUrl).host},
    browserHosts: {Env.webAppUri.host},
    userAgent: () => Env.userAgent,
  );
  ref.onDispose(discovery.close);
  return discovery;
});

final secureStorageServicePOD = Provider<SecureStorageService>((ref) => SecureStorageService());

final localDBServicePOD = Provider<LocalDBService>((ref) => LocalDBService());

final inAppPurchasePOD = Provider((ref) => InAppPurchase.instance);

final wireguardServicePOD = Provider((ref) => WireguardDart());
final openVpnServicePOD = Provider((ref) => OpenVPNDart());
final vlessServicePOD = Provider((ref) => VlessDart());

final appLinksPOD = Provider((ref) => AppLinks());

final networkServicePOD = Provider<DioNetworkService>((ref) {
  final dio = ref.watch(vpnApiDioPOD);

  return DioNetworkService(dio);
});

final vpnApiDioPOD = Provider<Dio>((ref) {
  final options = ref.watch(dioOptionsPOD);
  final logger = ref.watch(loggerPOD);
  final sessionStore = ref.watch(authSessionStorePOD);
  final dio = Dio(options);
  dio.httpClientAdapter = DiscoveryAdapter(
    dio.httpClientAdapter,
    ref.watch(domainDiscoveryPOD),
    logger: logger,
  );

  dio.interceptors.addAll([
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        if (sessionStore.accessToken != null) {
          options.headers['Authorization'] = 'Bearer ${sessionStore.accessToken}';
        }
        options.headers['Accept-Charset'] = 'utf-8'; // Force UTF-8 encoding
        return handler.next(options);
      },
    ),
    RefreshTokenInterceptor(dio: dio, logger: logger),
    // Ahead of the retries: re-types the aborts they would otherwise skip.
    TransportErrorsInterceptor(),
    RetryRequestInterceptor(dio: dio),
    // After the retries, which would skip an error it had already mapped.
    ConnectionErrorsInterceptor(),
    if (kDebugMode || Env.flavor == Flavor.dev) DioNetworkLoggerInterceptor(),
    ApiErrorsInterceptor(),
    // read, not watch: an invalidated store must not tear down the API client.
    ApiFailureEventInterceptor(() => ref.read(analyticsStorePOD)),
    if (kDebugMode)
      TalkerDioLogger(
        talker: logger,
        settings: const TalkerDioLoggerSettings(
          printRequestData: false,
          printResponseData: false,
          printErrorData: false,
        ),
      ),
    if (Env.flavor == Flavor.dev && Env.isAutomated) TestFlagsInterceptor(),
  ]);

  return dio;
});

final dioOptionsPOD = Provider(
  (ref) => BaseOptions(
    // ignore: avoid_redundant_argument_values
    baseUrl: Env.baseUrl,
    headers: {
      'Content-Type': 'application/json',
      'accept': 'application/json',
      'User-Agent': Env.userAgent,
      'x-client-version': Env.buildInfo.buildVersion,
      'x-client-platform': Platform.operatingSystem,
    },
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
    sendTimeout: const Duration(seconds: 15),
  ),
);

/// Separate from [vpnApiDioPOD] on purpose: Notifier authenticates with a
/// static public API key, so the bearer-token injector, [RefreshTokenInterceptor]
/// and [ApiErrorsInterceptor] must not be attached here.
final notifierDioPOD = Provider<Dio>((ref) {
  // Shares the app's base options (headers, timeouts) so a header rename or
  // timeout change cannot silently skip Notifier; only the host and the auth
  // scheme differ.
  final options = ref.watch(dioOptionsPOD);
  final dio = Dio(
    options.copyWith(
      baseUrl: Env.notifierBaseUrl,
      headers: {...options.headers, 'Authorization': 'Bearer ${Env.notifierPublicApiKey}'},
    ),
  );

  dio.interceptors.addAll([
    // Ahead of the retries: re-types the aborts they would otherwise skip.
    TransportErrorsInterceptor(),
    RetryRequestInterceptor(dio: dio),
    ConnectionErrorsInterceptor(),
    if (kDebugMode || Env.flavor == Flavor.dev) DioNetworkLoggerInterceptor(),
  ]);

  return dio;
});

final notifierServicePOD = Provider<NotifierService>(
  (ref) => RestNotifierService(dio: ref.watch(notifierDioPOD), logger: ref.watch(loggerPOD)),
);

final vpnApiMQTTPOD = Provider<MQTTService>((ref) {
  final logger = ref.watch(loggerPOD);
  final remoteConfigStore = ref.watch(remoteConfigStorePOD);

  return MQTTService(
    Env.mqttUrl,
    Env.mqttUsername,
    Env.mqttPassword,
    generateUuidV4().truncate(23),
    logger,
    () => remoteConfigStore.mqttExperiment,
  );
});

final vpnApiPOD = Provider<VpnApi>((ref) {
  final dio = ref.watch(vpnApiDioPOD);

  return VpnApi(dio: dio);
});

final subscriptionServicePOD = Provider<SubscriptionRepository>((ref) {
  final api = ref.watch(vpnApiPOD);
  final inAppPurchase = ref.watch(inAppPurchasePOD);
  final logger = ref.watch(loggerPOD);

  return RestSubscriptionRepository(
    api: api,
    inAppPurchase: inAppPurchase,
    logger: logger,
    secureStorage: ref.watch(secureStorageServicePOD),
  );
});

final apiServicePOD = Provider<ApiService>((ref) {
  final api = ref.watch(vpnApiPOD);
  final logger = ref.watch(loggerPOD);

  return RestApiService(api: api, logger: logger);
});

final externalApiServicePOD = Provider<ExternalApiService>((ref) {
  final networkService = ref.watch(externalNetworkServicePOD);
  final logger = ref.watch(loggerPOD);

  return RestExternalApiService(networkService, logger);
});

final externalNetworkServicePOD = Provider<NetworkService>((ref) {
  final dio = Dio(ref.watch(dioOptionsPOD));
  dio.interceptors.addAll([TransportErrorsInterceptor(), RetryRequestInterceptor(dio: dio)]);

  return DioNetworkService(dio);
});

final tunnelHealthProbePOD = Provider<TunnelHealthProbe>((ref) {
  // Deliberately interceptor-free: RetryRequestInterceptor would retry a
  // failing leg and report the sum of the attempts as the latency.
  const timeout = kProbeTimeout;
  // Its own BaseOptions, not dioOptionsPOD's: that carries the VPN API's
  // baseUrl and JSON headers, none of which apply to these absolute, plain
  // text URLs. receiveTimeout is set per request by the probe itself.
  final dio = Dio(BaseOptions(connectTimeout: timeout));
  // The store below is re-created on every logout, so without this each cycle
  // abandons a client holding its keep-alive sockets open.
  ref.onDispose(() => dio.close(force: true));

  // The logger only observes — it never retries or mutates — so it is safe on
  // a measuring client, unlike the retry interceptor above.
  if (kDebugMode || Env.flavor == Flavor.dev) {
    dio.interceptors.add(DioNetworkLoggerInterceptor());
  }

  return HttpTunnelHealthProbe(
    dio,
    ref.watch(loggerPOD),
    timeout: timeout,
    // Server addresses, not the user's — safe to report, and the only warning
    // anyone gets that the configured control IP has moved.
    onControlAddressesStale: (resolved) => ref
        .read(analyticsStorePOD)
        .logEvent(
          AnalyticsEvent.tunnelHealthControlIpStale,
          parameters: {'resolved': resolved.join(',')},
        ),
  );
});

final diagnosticsProbePOD = Provider<DiagnosticsProbe>((ref) {
  final discovery = ref.watch(domainDiscoveryPOD);
  return NetworkDiagnosticsProbe(
    ref.watch(vpnApiPOD).getInfrastructure(),
    apiHost: () async => (await discovery.cachedCandidates(Uri.parse(Env.baseUrl))).first.host,
  );
});

/// Dev-only QA tooling. Harmless in production: the endpoints are not mounted
/// there, so every call returns 404.
final testTrafficServicePOD = Provider<TestTrafficService>(
  (ref) => TestTrafficService(ref.watch(vpnApiPOD).getConnection()),
);

final tunnelHealthReporterPOD = Provider<TunnelHealthReporter>(
  (ref) => RestTunnelHealthReporter(
    api: ref.watch(vpnApiPOD).getConnection(),
    logger: ref.watch(loggerPOD),
    queue: TunnelHealthReportQueue(ref.watch(sharedPreferenceServicePOD), ref.watch(loggerPOD)),
    clock: DateTime.now,
    // Read-only on purpose: getWireguardKey() mints and persists a keypair on
    // a miss, which a telemetry field must never do. OpenVPN sends ''.
    publicKey: () async => await ref.read(secureStorageServicePOD).getWireguardPublicKey() ?? '',
    deviceId: () => ref.read(deviceIDStorePOD).deviceId,
    originCountry: () => ref.read(realIPInfoStorePOD).info?.country ?? '',
    internetType: () async => (await Connectivity().checkConnectivity()).reportLabel,
    osType: Platform.operatingSystem,
    appVersion: Env.buildInfo.buildVersion,
  ),
);

final authServicePOD = Provider<AuthRepository>((ref) {
  final api = ref.watch(vpnApiPOD);
  final networkService = ref.watch(networkServicePOD);
  final authSessionStore = ref.watch(authSessionStorePOD);
  final logger = ref.watch(loggerPOD);

  return RestAuthRepository(
    securedStorage: ref.watch(secureStorageServicePOD),
    localDb: ref.watch(localDBServicePOD),
    api: api,
    networkService: networkService,
    authSession: authSessionStore,
    logger: logger,
    resolveWebUrl: ref.watch(domainDiscoveryPOD).resolveBrowserUrl,
  );
});

/// Plain Talker. The Crashlytics-forwarding observer is attached later by
/// AppInitializer; keeping it Firebase-free here lets the many providers
/// that transitively watch loggerPOD be built before Firebase is up.
final loggerPOD = Provider<Talker>((ref) => Talker(settings: appTalkerSettings()));

final remoteConfigClientPOD = Provider<ConfigCatClient>(
  (ref) => ConfigCatClient.get(
    sdkKey: Env.remoteConfigSdkKey,
    options: ConfigCatOptions(
      pollingMode: PollingMode.manualPoll(),
      logger: Env.flavor.isDev ? ConfigCatLogger() : null,
      cache: ConfigCatPreferencesCache(ref.watch(sharedPreferenceServicePOD)),
    ),
  ),
);

final abTestingClientPOD = Provider<ConfigCatClient>(
  (ref) => ConfigCatClient.get(
    sdkKey: Env.abTestingSdkKey,
    options: ConfigCatOptions(
      pollingMode: PollingMode.lazyLoad(
        cacheRefreshInterval: Duration(seconds: Env.flavor.isDev ? 30 : 60 * 180),
      ),
      logger: Env.flavor.isDev ? ConfigCatLogger() : null,
      cache: ConfigCatPreferencesCache(ref.watch(sharedPreferenceServicePOD)),
    ),
  ),
);

final filterServicePOD = Provider<FilterService>((ref) => FilterService());

final locationsServicePOD = Provider<LocationsService>((ref) {
  final api = ref.watch(vpnApiPOD);
  return LocationsService(api.getConnection());
});

final assetsServicePOD = Provider((_) => const AssetsService());

final favoriteIpsAvailabilityServicePOD = Provider<FavoriteIpsAvailabilityService>(
  (ref) => RestFavoriteIpsAvailabilityService(ref.watch(vpnApiDioPOD)),
);

final newsCenterServicePOD = Provider<NewsCenterRepository>(
  (ref) => RestNewsCenterRepository(
    api: ref.watch(vpnApiPOD).getNewscenter(),
    prefs: ref.watch(sharedPreferenceServicePOD),
    originCountry: () => ref.read(realIPInfoStorePOD).info?.country ?? '',
    osType: Platform.operatingSystem,
    appVersion: Env.buildInfo.buildVersion,
  ),
);

final wireguardKeyRepositoryPOD = Provider<WireguardKeyRepository>(
  (ref) => WireguardKeyRepository(
    wireguardService: ref.watch(wireguardServicePOD),
    secureStorageService: ref.watch(secureStorageServicePOD),
    analyticsLogger: ref.watch(analyticsStorePOD).logEvent,
  ),
);
