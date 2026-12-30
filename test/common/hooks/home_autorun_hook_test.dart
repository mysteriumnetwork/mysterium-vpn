import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mobx/mobx.dart' hide when;
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/constants/constants.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/hooks/home_autorun_hook.dart';
import 'package:mysterium_vpn/generated/l10n.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:mysterium_vpn/stores/vpn_error.dart';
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

  group('a connect refused while a session is up', () {
    const france = VPNLocation(
      id: 'FR',
      ipType: IPType.datacenter,
      translations: {'en': 'france'},
      countryCode: 'FR',
    );
    const paris = VPNLocation(
      id: 'paris',
      ipType: IPType.datacenter,
      translations: {'en': 'paris'},
      countryCode: 'FR',
    );
    const berlin = VPNLocation(
      id: 'berlin',
      ipType: IPType.datacenter,
      translations: {'en': 'berlin'},
      countryCode: 'DE',
    );

    late SelectedLocationStore selection;
    late Observable<bool> isLoading;

    setUp(() => isLoading = Observable(false));

    /// Emits [error] while connected in Paris.
    Future<void> emit(WidgetTester tester, VpnError error) async {
      final emitted = Observable<VpnError?>(null);
      final vpn = MockVpnStore();
      when(vpn.connectionError).thenAnswer((_) => emitted.value);
      when(vpn.isLoading).thenAnswer((_) => isLoading.value);
      when(vpn.vpnConnection)
          .thenReturn(const VpnConnection(connectionIP: '1.1.1.1', location: paris, hash: 'x'));
      selection = SelectedLocationStore();
      final preferences = MockUserPreferencesStore();
      when(preferences.nextPromptToShow).thenReturn(UserPromptType.none);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            userPreferencesStorePOD.overrideWithValue(preferences),
            authSessionStorePOD.overrideWithValue(MockAuthSessionStore()),
            vpnStorePOD.overrideWithValue(vpn),
            pushNotificationsStorePOD.overrideWithValue(MockPushNotificationsStore()),
            reviewPromptStorePOD.overrideWithValue(MockReviewPromptStore()),
            subscriptionOnboardingStorePOD.overrideWithValue(MockSubscriptionOnboardingStore()),
            udpBlockedSuggestionStorePOD.overrideWithValue(MockUdpBlockedSuggestionStore()),
            tunnelHealthStorePOD.overrideWithValue(MockTunnelHealthStore()),
            analyticsStorePOD.overrideWithValue(MockAnalyticsStore()),
            connectionDisplayStorePOD.overrideWithValue(MockConnectionDisplayStore()),
            selectedLocationStorePOD.overrideWithValue(selection),
          ],
          child: MaterialApp(
            scaffoldMessengerKey: snackbarKey,
            theme: DesignSystem.lightTheme,
            localizationsDelegates: testLocalizationsDelegates,
            supportedLocales: testSupportedLocales,
            home: const Scaffold(body: _Host()),
          ),
        ),
      );
      runInAction(() => emitted.value = error);
      await tester.pump();
      verify(vpn.consumeConnectionError()).called(1);
    }

    testWidgets('is named, and its place goes on the card', (tester) async {
      await emit(tester, VpnError(VpnErrorType.locationUnavailable, location: berlin));

      expect(find.text('Berlin is not available'), findsOneWidget);
      expect(selection.value, berlin);
    });

    for (final (picked, reason) in [
      (null, 'goes on the card once the connect is over'),
      (france, 'leaves a pick made in the meantime'),
    ]) {
      testWidgets(reason, (tester) async {
        isLoading = Observable(true);
        await emit(tester, VpnError(VpnErrorType.locationUnavailable, location: berlin));
        expect(selection.value, isNull);

        selection.value = picked;
        runInAction(() => isLoading.value = false);
        expect(selection.value, picked ?? berlin);
      });
    }

    testWidgets('leaves the card when the next connect starts', (tester) async {
      await emit(tester, VpnError(VpnErrorType.locationUnavailable, location: berlin));
      expect(selection.value, berlin);

      runInAction(() => isLoading.value = true);
      expect(selection.value, isNull);
    });

    testWidgets('leaves alone what was picked instead when a connect starts', (tester) async {
      await emit(tester, VpnError(VpnErrorType.locationUnavailable, location: berlin));
      selection.value = france;

      runInAction(() => isLoading.value = true);
      expect(selection.value, france);
    });

    testWidgets('is forgotten when Home goes before the connect is over', (tester) async {
      isLoading = Observable(true);
      await emit(tester, VpnError(VpnErrorType.locationUnavailable, location: berlin));
      await tester.pumpWidget(const SizedBox.shrink());

      runInAction(() => isLoading.value = false);
      expect(selection.value, isNull);
    });

    testWidgets('for the place we are in leaves the card alone', (tester) async {
      await emit(tester, VpnError(VpnErrorType.locationUnavailable, location: france));

      expect(find.text('France is not available'), findsOneWidget);
      expect(selection.value, isNull);
    });

    testWidgets('for a favorite IP picks nothing', (tester) async {
      await emit(tester, VpnError(VpnErrorType.favoriteIpUnavailable));

      expect(find.text(S.current.favoriteIpUnavailableError), findsOneWidget);
      expect(selection.value, isNull);
    });
  });
}
