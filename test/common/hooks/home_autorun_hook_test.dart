import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/hooks/home_autorun_hook.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/stores/stores.dart';

import 'home_autorun_hook_test.mocks.dart';

@GenerateNiceMocks([
  MockSpec<VpnStore>(),
  MockSpec<UserPreferencesStore>(),
  MockSpec<AuthSessionStore>(),
  MockSpec<PushNotificationsStore>(),
  MockSpec<ReviewPromptStore>(),
  MockSpec<SubscriptionOnboardingStore>(),
  MockSpec<UdpBlockedSuggestionStore>(),
  MockSpec<TunnelHealthStore>(),
  MockSpec<AnalyticsStore>(),
  MockSpec<ConnectionDisplayStore>(),
  MockSpec<SelectedLocationStore>(),
])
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
}
