import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mobx/mobx.dart' hide when;
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/providers/repository_providers.dart';
import 'package:mysterium_vpn/providers/service_providers.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/repositories/repositories.dart';
import 'package:mysterium_vpn/services/services.dart';
import 'package:mysterium_vpn/stores/stores.dart';

import 'store_disposal_test.mocks.dart';

@GenerateNiceMocks([
  MockSpec<ApiService>(),
  MockSpec<AnalyticsStore>(),
  MockSpec<RealIPInfoStore>(),
  MockSpec<PromptsRepository>(),
  MockSpec<PushNotificationsStore>(),
  MockSpec<AuthSessionStore>(),
  MockSpec<SubscriptionStore>(),
  MockSpec<SubscriptionOnboardingStore>(),
  MockSpec<RemoteConfigStore>(),
  MockSpec<ConnectionSettingsRepository>(),
])
void main() {
  late MockApiService api;
  late MockAuthSessionStore auth;
  late MockConnectionSettingsRepository settings;
  late MockRemoteConfigStore config;
  late Observable<AuthStatus> status;

  ProviderContainer makeContainer() {
    final realIp = MockRealIPInfoStore();
    when(realIp.infoFuture)
        .thenAnswer((_) => ObservableFuture.value(const IPInfo(city: 'c', country: 'DE', ip: '')));
    final prompts = MockPromptsRepository();
    when(prompts.marketingConsentShown()).thenAnswer((_) async => true);
    when(prompts.appOpenCount()).thenAnswer((_) async => 0);
    when(prompts.noneSubsOnboardingCompleted()).thenAnswer((_) async => true);
    final push = MockPushNotificationsStore();
    when(push.shouldShowPushNotificationsPermissionPrompt()).thenAnswer((_) async => false);
    final onboarding = MockSubscriptionOnboardingStore();
    when(onboarding.shouldShow()).thenAnswer((_) async => false);

    final container = ProviderContainer(
      overrides: [
        apiServicePOD.overrideWithValue(api),
        analyticsStorePOD.overrideWithValue(MockAnalyticsStore()),
        realIPInfoStorePOD.overrideWithValue(realIp),
        promptsRepositoryPOD.overrideWithValue(prompts),
        pushNotificationsStorePOD.overrideWithValue(push),
        authSessionStorePOD.overrideWithValue(auth),
        subscriptionStorePOD.overrideWithValue(MockSubscriptionStore()),
        subscriptionOnboardingStorePOD.overrideWithValue(onboarding),
        remoteConfigStorePOD.overrideWithValue(config),
        connectionSettingsRepositoryPOD.overrideWithValue(settings),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  setUp(() {
    api = MockApiService();
    auth = MockAuthSessionStore();
    settings = MockConnectionSettingsRepository();
    config = MockRemoteConfigStore();
    when(config.isProtocolPickerAvailable).thenReturn(true);
    status = Observable(AuthStatus.unauthenticated);
    when(auth.status).thenAnswer((_) => status.value);
    when(auth.isAuthenticated).thenAnswer((_) => status.value == AuthStatus.authenticated);
    when(auth.userFuture).thenAnswer((_) => ObservableFuture.value(null));
    when(api.createMarketingContact(country: anyNamed('country'))).thenAnswer((_) async => {});
    when(api.getMarketingContactStatus()).thenAnswer((_) async => false);
    when(settings.protocolType()).thenAnswer((_) async => ProtocolType.wireguard);
  });

  test('a rebuilt UserPreferencesStore leaves no live reaction behind', () async {
    makeContainer()
      ..read(userPreferencesStorePOD)
      ..invalidate(userPreferencesStorePOD)
      ..read(userPreferencesStorePOD);

    runInAction(() => status.value = AuthStatus.authenticated);
    await pumpEventQueue();

    verify(api.getMarketingContactStatus()).called(1);
  });

  test('a rebuilt VpnProtocolStore leaves no live reaction behind', () async {
    makeContainer()
      ..read(vpnProtocolStorePOD)
      ..invalidate(vpnProtocolStorePOD)
      ..read(vpnProtocolStorePOD);

    runInAction(() => status.value = AuthStatus.authenticated);
    await pumpEventQueue();

    verify(settings.protocolType()).called(1);
  });
}
