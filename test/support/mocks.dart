import 'package:app_links/app_links.dart';
import 'package:configcat_client/configcat_client.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:dio/dio.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:mockito/annotations.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/repositories/repositories.dart';
import 'package:mysterium_vpn/services/data/storage.dart';
import 'package:mysterium_vpn/services/services.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:mysterium_vpn/stores/subscription_cancellation_store.dart';
import 'package:mysterium_vpn/stores/subscription_config_store.dart';
import 'package:mysterium_vpn/stores/subscription_plans_store.dart';
import 'package:mysterium_vpn/stores/subscription_purchase_store.dart';
import 'package:openvpn_dart/openvpn_dart.dart';
import 'package:talker/talker.dart';
import 'package:vless_dart/vless_dart.dart';
import 'package:vpn_api/vpn_api.dart' as api;
import 'package:wireguard_dart/wireguard_dart.dart';

@GenerateNiceMocks([
  MockSpec<ABTestingStore>(),
  MockSpec<AnalyticsStore>(),
  MockSpec<AndroidDeviceInfo>(),
  MockSpec<ApiService>(),
  MockSpec<AppLinks>(),
  MockSpec<AppSettingsRepository>(),
  MockSpec<AssetsService>(),
  MockSpec<api.Authentication>(),
  MockSpec<AuthRepository>(),
  MockSpec<AuthSessionGateway>(),
  MockSpec<AuthSessionStore>(),
  MockSpec<AuthStore>(),
  MockSpec<BannersStore>(),
  MockSpec<ConfigCatClient>(),
  MockSpec<api.Connection>(),
  MockSpec<ConnectionDecisionStore>(),
  MockSpec<ConnectionDisplayStore>(),
  MockSpec<ConnectionSettingsRepository>(),
  MockSpec<ConnectionsLimitStore>(),
  MockSpec<Connectivity>(),
  MockSpec<CrashlyticsRepository>(),
  MockSpec<DeviceIDStore>(),
  MockSpec<DeviceInfoPlugin>(),
  MockSpec<DiagnosticsProbe>(),
  MockSpec<DiagnosticsStore>(),
  MockSpec<Dio>(),
  MockSpec<DNSStore>(),
  MockSpec<api.EmailMarketing>(),
  MockSpec<ExternalApiService>(),
  MockSpec<FavoriteIpsAvailabilityService>(),
  MockSpec<FavoriteIpsStore>(),
  MockSpec<FilterService>(),
  MockSpec<FirebaseMessaging>(),
  MockSpec<FlutterLocalNotificationsPlugin>(),
  MockSpec<api.GetPlanResponse>(),
  MockSpec<InAppPurchase>(),
  MockSpec<api.Infrastructure>(),
  MockSpec<IosDeviceInfo>(),
  MockSpec<IpRefreshExhaustionStore>(),
  MockSpec<LocalDBService>(),
  MockSpec<LocaleStore>(),
  MockSpec<LocationsQueryStore>(),
  MockSpec<LocationsRepository>(),
  MockSpec<LocationsService>(),
  MockSpec<LocationsStore>(),
  MockSpec<MacOsDeviceInfo>(),
  MockSpec<MQTTService>(),
  MockSpec<MqttStore>(),
  MockSpec<NetworkService>(),
  MockSpec<NetworkStatisticsStore>(),
  MockSpec<api.Newscenter>(),
  MockSpec<NewsCenterRepository>(),
  MockSpec<NewsCenterStore>(),
  MockSpec<NotificationsRepository>(),
  MockSpec<NotifierService>(),
  MockSpec<OpenVPNDart>(),
  MockSpec<OpenVpnRepository>(),
  MockSpec<ProductDetails>(),
  MockSpec<PromotionalContentStore>(),
  MockSpec<PromptsRepository>(),
  MockSpec<PurchasableProduct>(),
  MockSpec<PushNotificationsStore>(),
  MockSpec<RealIPInfoStore>(),
  MockSpec<RecentLocationsRepository>(),
  MockSpec<RecentLocationsStore>(),
  MockSpec<RefreshIPStore>(),
  MockSpec<RefreshResult>(),
  MockSpec<RemoteConfigStore>(),
  MockSpec<ReviewPromptRepository>(),
  MockSpec<ReviewPromptStore>(),
  MockSpec<SecureStorageService>(),
  MockSpec<SelectedLocationStore>(),
  MockSpec<SharedPreferenceService>(),
  MockSpec<api.Subscription>(as: #MockApiSubscription),
  MockSpec<Subscription>(),
  MockSpec<SubscriptionCancellationStore>(),
  MockSpec<api.SubscriptionConfigResponse>(),
  MockSpec<SubscriptionConfigStore>(),
  MockSpec<SubscriptionOnboardingStore>(),
  MockSpec<SubscriptionPlanFeatures>(),
  MockSpec<SubscriptionPlansStore>(),
  MockSpec<SubscriptionPurchaseStore>(),
  MockSpec<SubscriptionRepository>(),
  MockSpec<SubscriptionStore>(),
  MockSpec<Talker>(),
  MockSpec<api.Terms>(),
  MockSpec<TermsConditionsStore>(),
  MockSpec<ThemeStore>(),
  MockSpec<TunnelHealthProbe>(),
  MockSpec<TunnelHealthReporter>(),
  MockSpec<TunnelHealthStore>(),
  MockSpec<UdpBlockedSuggestionStore>(),
  MockSpec<UnavailableLocationsStore>(),
  MockSpec<UpdateAvailableStore>(),
  MockSpec<UserIntentsStore>(),
  MockSpec<UserPreferencesStore>(),
  MockSpec<VlessDart>(),
  MockSpec<VlessRepository>(),
  MockSpec<api.VpnApi>(),
  MockSpec<VpnProtocolStore>(),
  MockSpec<VpnRepository>(),
  MockSpec<VpnStore>(),
  MockSpec<WindowsDeviceInfo>(),
  MockSpec<WireguardDart>(),
  MockSpec<WireguardKeyRepository>(),
  MockSpec<WireguardRepository>(),
])
export 'mocks.mocks.dart';
