import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/constants/constants.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/hooks/home_autorun_hook.dart';
import 'package:mysterium_vpn/generated/l10n.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';

import '../../support/mocks.dart';
import '../../support/test_localizations.dart';

class _Host extends HookWidget {
  const _Host();

  @override
  Widget build(BuildContext context) {
    useHomeAutorun();
    return const SizedBox();
  }
}

void main() {
  testWidgets('a preferences store rebuilt on re-login still shows its prompts', (tester) async {
    final auth = MockAuthSessionStore();
    when(auth.isAuthenticated).thenReturn(true);
    final before = MockUserPreferencesStore();
    when(before.nextPromptToShow).thenReturn(UserPromptType.none);
    final after = MockUserPreferencesStore();
    when(after.nextPromptToShow).thenReturn(UserPromptType.subscriptionOnboarding);
    when(after.isPromptShown(any)).thenReturn(false);
    UserPreferencesStore current = before;

    final container = ProviderContainer(
      overrides: [
        userPreferencesStorePOD.overrideWith((_) => current),
        authSessionStorePOD.overrideWithValue(auth),
        vpnStorePOD.overrideWithValue(MockVpnStore()),
        pushNotificationsStorePOD.overrideWithValue(MockPushNotificationsStore()),
        reviewPromptStorePOD.overrideWithValue(MockReviewPromptStore()),
        subscriptionOnboardingStorePOD.overrideWithValue(MockSubscriptionOnboardingStore()),
        udpBlockedSuggestionStorePOD.overrideWithValue(MockUdpBlockedSuggestionStore()),
        tunnelHealthStorePOD.overrideWithValue(MockTunnelHealthStore()),
        analyticsStorePOD.overrideWithValue(MockAnalyticsStore()),
        connectionDisplayStorePOD.overrideWithValue(MockConnectionDisplayStore()),
        selectedLocationStorePOD.overrideWithValue(MockSelectedLocationStore()),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: _Host()),
      ),
    );

    current = after;
    container.invalidate(userPreferencesStorePOD);
    await tester.pump();

    verify(after.markPromptAsShown(UserPromptType.subscriptionOnboarding)).called(1);
  });

  group('UDP found blocked on WireGuard', () {
    late MockVpnStore vpn;
    late MockVpnProtocolStore protocolStore;
    late UdpBlockedSuggestionStore suggestions;

    setUp(() {
      vpn = MockVpnStore();
      protocolStore = MockVpnProtocolStore();
      when(protocolStore.isProtocolPickerAvailable).thenReturn(true);
      when(protocolStore.availableProtocols).thenReturn(ProtocolType.values);
      when(vpn.switchProtocolAndReconnect(any))
          .thenAnswer((_) async => ProtocolSwitchOutcome.switched);
    });

    /// Mounts Home's reactions, then reports a blocked network to them.
    Future<void> detectBlock(WidgetTester tester) async {
      final auth = MockAuthSessionStore();
      when(auth.isAuthenticated).thenReturn(true);
      final preferences = MockUserPreferencesStore();
      when(preferences.nextPromptToShow).thenReturn(UserPromptType.none);
      suggestions = UdpBlockedSuggestionStore(
        MockRemoteConfigStore(),
        protocolStore,
        auth,
        MockAnalyticsStore(),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            userPreferencesStorePOD.overrideWithValue(preferences),
            authSessionStorePOD.overrideWithValue(auth),
            vpnStorePOD.overrideWithValue(vpn),
            pushNotificationsStorePOD.overrideWithValue(MockPushNotificationsStore()),
            reviewPromptStorePOD.overrideWithValue(MockReviewPromptStore()),
            subscriptionOnboardingStorePOD.overrideWithValue(MockSubscriptionOnboardingStore()),
            udpBlockedSuggestionStorePOD.overrideWithValue(suggestions),
            tunnelHealthStorePOD.overrideWithValue(MockTunnelHealthStore()),
            analyticsStorePOD.overrideWithValue(MockAnalyticsStore()),
            connectionDisplayStorePOD.overrideWithValue(MockConnectionDisplayStore()),
            selectedLocationStorePOD.overrideWithValue(MockSelectedLocationStore()),
          ],
          child: MaterialApp(
            scaffoldMessengerKey: snackbarKey,
            theme: DesignSystem.lightTheme,
            locale: testLocale,
            localizationsDelegates: testLocalizationsDelegates,
            supportedLocales: testSupportedLocales,
            home: const Scaffold(body: _Host()),
          ),
        ),
      );
      suggestions.onUdpBlocked('timeout');
      await tester.pumpAndSettle();
    }

    testWidgets('offers VLESS and connects over it once confirmed', (tester) async {
      await detectBlock(tester);

      expect(find.textContaining('VLESS connects in a different way'), findsOneWidget);
      await tester.tap(find.text('Switch to VLESS'));
      await tester.pumpAndSettle();

      verify(vpn.switchProtocolAndReconnect(ProtocolType.vless)).called(1);
      expect(find.textContaining('Switched to VLESS.'), findsOneWidget);
    });

    testWidgets('offers OpenVPN where VLESS is turned off', (tester) async {
      when(protocolStore.availableProtocols)
          .thenReturn([ProtocolType.wireguard, ProtocolType.openvpn]);

      await detectBlock(tester);
      await tester.tap(find.text('Switch to OpenVPN'));
      await tester.pumpAndSettle();

      verify(vpn.switchProtocolAndReconnect(ProtocolType.openvpn)).called(1);
      expect(find.textContaining('Switched to OpenVPN.'), findsOneWidget);
    });

    testWidgets('leaves the protocol alone when declined', (tester) async {
      await detectBlock(tester);

      await tester.tap(find.text(S.current.notNowBtn));
      await tester.pumpAndSettle();

      verifyNever(vpn.switchProtocolAndReconnect(any));
    });
  });
}
