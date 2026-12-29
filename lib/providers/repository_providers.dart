import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/utils/utils.dart';
import 'package:mysterium_vpn/providers/service_providers.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/repositories/repositories.dart';

final authFlowRepositoryPOD = Provider<AuthFlowRepository>(
  (ref) => LocalAuthFlowRepository(ref.watch(secureStorageServicePOD)),
);

final crashlyticsRepositoryPOD = Provider<CrashlyticsRepository>(
  (ref) => FirebaseCrashlyticsRepository(),
);

final reviewPromptRepositoryPOD = Provider<ReviewPromptRepository>(
  (ref) => LocalReviewPromptRepository(ref.watch(sharedPreferenceServicePOD)),
);

final appSettingsRepositoryPOD = Provider<AppSettingsRepository>(
  (ref) => LocalAppSettingsRepository(ref.watch(sharedPreferenceServicePOD)),
);

final promptsRepositoryPOD = Provider<PromptsRepository>(
  (ref) => LocalPromptsRepository(ref.watch(localDBServicePOD)),
);

final connectionSettingsRepositoryPOD = Provider<ConnectionSettingsRepository>(
  (ref) => LocalConnectionSettingsRepository(
    db: ref.watch(localDBServicePOD),
    prefs: ref.watch(sharedPreferenceServicePOD),
  ),
);

final sessionRepositoryPOD = Provider<SessionRepository>(
  (ref) => LocalSessionRepository(
    secureStorage: ref.watch(secureStorageServicePOD),
    db: ref.watch(localDBServicePOD),
  ),
);

final ipInfoRepositoryPOD = Provider<IpInfoRepository>(
  (ref) => RestIpInfoRepository(
    api: ref.watch(externalApiServicePOD),
    preferences: ref.watch(sharedPreferenceServicePOD),
    settings: ref.watch(connectionSettingsRepositoryPOD),
    // Exhaustive, so a new protocol cannot be left out of the tunnel check.
    tunnels: [
      for (final protocol in ProtocolType.values)
        switch (protocol) {
          ProtocolType.wireguard => ref.watch(wireguardRepositoryPOD),
          ProtocolType.openvpn => ref.watch(openVpnRepositoryPOD),
          ProtocolType.vless => ref.watch(vlessRepositoryPOD),
        },
    ],
  ),
);

final deviceIdRepositoryPOD = Provider<DeviceIdRepository>(
  (ref) => PlatformDeviceIdRepository(secureStorageService: ref.watch(secureStorageServicePOD)),
);

final favoriteIpsRepositoryPOD = Provider<FavoriteIpsRepository>(
  (ref) => LocalFavoriteIpsRepository(
    db: ref.watch(localDBServicePOD),
    availabilityService: ref.watch(favoriteIpsAvailabilityServicePOD),
  ),
);

final recentLocationsRepositoryPOD = Provider<RecentLocationsRepository>(
  (ref) => LocalRecentLocationsRepository(ref.watch(localDBServicePOD)),
);

final locationsRepositoryPOD = Provider<LocationsRepository>(
  (ref) => RestLocationsRepository(
    connection: ref.watch(vpnApiPOD).getConnection(),
    db: ref.watch(localDBServicePOD),
    session: ref.watch(authSessionStorePOD),
  ),
);

final wireguardRepositoryPOD = Provider<WireguardRepository>(
  (ref) => WireguardRepository(
    service: ref.watch(wireguardServicePOD),
    logger: ref.watch(loggerPOD),
    wireguardKeyRepository: ref.watch(wireguardKeyRepositoryPOD),
    apiService: ref.watch(apiServicePOD),
    // read, not watch: an invalidated store must not replace the repository.
    splitTunnel: () => ref.read(splitTunnelStorePOD),
  ),
);

final openVpnRepositoryPOD = Provider<OpenVpnRepository>(
  (ref) => OpenVpnRepository(
    service: ref.watch(openVpnServicePOD),
    logger: ref.watch(loggerPOD),
    apiService: ref.watch(apiServicePOD),
  ),
);

final vlessRepositoryPOD = Provider<VlessRepository>(
  (ref) => VlessRepository(
    service: ref.watch(vlessServicePOD),
    logger: ref.watch(loggerPOD),
    apiService: ref.watch(apiServicePOD),
    // read, not watch: an invalidated store must not replace the repository.
    splitTunnel: () => ref.read(splitTunnelStorePOD),
  ),
);

final notifierRegistrationRepositoryPOD = Provider<NotifierRegistrationRepository>(
  (ref) => LocalNotifierRegistrationRepository(ref.watch(sharedPreferenceServicePOD)),
);

final termsConditionsRepositoryPOD = Provider<TermsConditionsRepository>(
  (ref) => RestTermsConditionsRepository(api: ref.watch(vpnApiPOD), logger: ref.watch(loggerPOD)),
);

final pushNotificationsRepositoryPOD = Provider<NotificationsRepository>(
  (ref) => isPushSupported()
      ? FcmNotificationsRepository(
          logger: ref.watch(loggerPOD),
          notifierService: ref.watch(notifierServicePOD),
          logNonFatal: ref.watch(analyticsStorePOD).logNonFatal,
        )
      : DesktopNotificationsRepository(),
);
