import 'package:beamer/beamer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mobx/mobx.dart' hide when;
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/hooks/connection_tile_state_hook.dart';
import 'package:mysterium_vpn/generated/l10n.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';

import '../support/mocks.dart';
import '../support/test_localizations.dart';

void main() {
  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  const testLocation = VPNLocation(
    id: 'DE',
    ipType: IPType.datacenter,
    translations: {'en': 'Germany'},
    countryCode: 'DE',
  );

  final activeSubscription = Subscription(active: true, expired: false, recurring: false);

  // State captured by _HookHarness — reset before each test.
  ConnectionTileState? capturedState;

  // Mocks — declared here, initialised in setUp.
  late MockVpnStore mockVpnStore;
  late MockConnectionDisplayStore mockConnectionDisplayStore;
  late MockAnalyticsStore mockAnalyticsStore;
  late MockSelectedLocationStore mockSelectedLocationStore;
  late MockLocationsStore mockLocationsStore;
  late MockUnavailableLocationsStore mockUnavailableLocationsStore;
  late MockABTestingStore mockAbTestingStore;
  late MockSubscriptionStore mockSubscriptionStore;
  late MockAuthSessionStore mockAuthSessionStore;

  setUp(() {
    capturedState = null;

    mockVpnStore = MockVpnStore();
    mockConnectionDisplayStore = MockConnectionDisplayStore();
    mockAnalyticsStore = MockAnalyticsStore();
    mockSelectedLocationStore = MockSelectedLocationStore();
    mockLocationsStore = MockLocationsStore();
    mockUnavailableLocationsStore = MockUnavailableLocationsStore();
    mockAbTestingStore = MockABTestingStore();
    mockSubscriptionStore = MockSubscriptionStore();
    mockAuthSessionStore = MockAuthSessionStore();
    when(mockAuthSessionStore.status).thenReturn(AuthStatus.authenticated);
    when(mockAuthSessionStore.isAuthenticated).thenReturn(true);

    // Default stubs — individual tests may override these.
    when(mockConnectionDisplayStore.hasDifferentSelection).thenReturn(false);
    when(mockConnectionDisplayStore.isLoading).thenReturn(false);
    when(mockConnectionDisplayStore.displayLocation).thenReturn(null);
    when(mockConnectionDisplayStore.parentLocation).thenReturn(null);
    when(mockConnectionDisplayStore.targetLocation).thenReturn(null);
    when(mockConnectionDisplayStore.isLocationAvailable).thenReturn(false);
    when(mockConnectionDisplayStore.connectionIP).thenReturn(null);
    when(mockConnectionDisplayStore.connectionIntent).thenReturn(null);

    when(mockVpnStore.isConnected).thenReturn(false);
    when(mockVpnStore.isLoading).thenReturn(false);
    when(mockVpnStore.location).thenReturn(null);
    when(mockVpnStore.connectingLocation).thenReturn(null);
    when(mockVpnStore.vpnStatus).thenReturn(VpnConnectionStatus.disconnected);

    when(mockSelectedLocationStore.value).thenReturn(null);

    when(mockLocationsStore.findParent(any)).thenReturn(null);

    when(mockUnavailableLocationsStore.unavailableLocations).thenReturn(const {});

    when(mockSubscriptionStore.subscriptionFuture)
        .thenAnswer((_) => ObservableFuture.value(activeSubscription));

    when(mockSubscriptionStore.residentialIPsAllowed).thenReturn(true);
    when(mockSubscriptionStore.hasResolvedPlan).thenReturn(true);
  });

  // ---------------------------------------------------------------------------
  // Harness widget
  // ---------------------------------------------------------------------------

  Widget buildHarness() => ProviderScope(
    overrides: [
      vpnStorePOD.overrideWithValue(mockVpnStore),
      connectionDisplayStorePOD.overrideWithValue(mockConnectionDisplayStore),
      analyticsStorePOD.overrideWithValue(mockAnalyticsStore),
      selectedLocationStorePOD.overrideWithValue(mockSelectedLocationStore),
      locationsStorePOD.overrideWithValue(mockLocationsStore),
      unavailableLocationsStorePOD.overrideWithValue(mockUnavailableLocationsStore),
      abTestingStorePOD.overrideWithValue(mockAbTestingStore),
      subscriptionStorePOD.overrideWithValue(mockSubscriptionStore),
      authSessionStorePOD.overrideWithValue(mockAuthSessionStore),
    ],
    child: BeamerProvider(
      routerDelegate: BeamerDelegate(
        locationBuilder: RoutesLocationBuilder(routes: {'/': (_, a, b) => const SizedBox.shrink()})
            .call,
      ),
      child: MaterialApp(
        locale: testLocale,
        localizationsDelegates: testLocalizationsDelegates,
        supportedLocales: testSupportedLocales,
        home: Consumer(
          builder: (_, ref, child) => _HookHarness(onState: (state) => capturedState = state),
        ),
      ),
    ),
  );

  // ---------------------------------------------------------------------------
  // Test cases
  // ---------------------------------------------------------------------------

  group('useConnectionTileState', () {
    testWidgets('not connected, no location → MainIpCardNotConnected', (tester) async {
      // Default stubs already set: isConnected=false, isLoading=false, displayLocation=null

      await tester.pumpWidget(buildHarness());
      await tester.pump();

      expect(capturedState, isNotNull);
      expect(capturedState!.status, isA<MainIpCardNotConnected>());
    });

    testWidgets('connected → MainIpCardConnected', (tester) async {
      when(mockVpnStore.isConnected).thenReturn(true);
      when(mockConnectionDisplayStore.displayLocation).thenReturn(testLocation);
      when(mockConnectionDisplayStore.isLocationAvailable).thenReturn(true);
      when(mockVpnStore.location).thenReturn(testLocation);

      await tester.pumpWidget(buildHarness());
      await tester.pump();

      expect(capturedState, isNotNull);
      expect(capturedState!.status, isA<MainIpCardConnected>());
    });

    testWidgets('loading → MainIpCardConnecting', (tester) async {
      when(mockVpnStore.isConnected).thenReturn(false);
      when(mockConnectionDisplayStore.isLoading).thenReturn(true);
      when(mockConnectionDisplayStore.displayLocation).thenReturn(testLocation);
      when(mockConnectionDisplayStore.isLocationAvailable).thenReturn(true);

      await tester.pumpWidget(buildHarness());
      await tester.pump();

      expect(capturedState, isNotNull);
      expect(capturedState!.status, isA<MainIpCardConnecting>());
    });

    testWidgets('a pending first subscription load disables the toggle', (tester) async {
      when(mockConnectionDisplayStore.displayLocation).thenReturn(testLocation);
      when(mockConnectionDisplayStore.isLocationAvailable).thenReturn(true);
      when(mockSubscriptionStore.isSubscriptionLoading).thenReturn(true);

      await tester.pumpWidget(buildHarness());
      await tester.pump();

      expect(capturedState!.onToggle, isNull);
      // Still the idle card: the plan is loading, the tunnel is not connecting.
      expect(capturedState!.status, isA<MainIpCardLocationSelected>());
    });

    testWidgets('a pending subscription load leaves disconnect available', (tester) async {
      // The card routes disconnect through the same callback, and the config
      // reloads on every access-token change — gating it would strand a
      // connected user.
      when(mockVpnStore.isConnected).thenReturn(true);
      when(mockConnectionDisplayStore.isLoading).thenReturn(false);
      when(mockConnectionDisplayStore.displayLocation).thenReturn(testLocation);
      when(mockConnectionDisplayStore.isLocationAvailable).thenReturn(true);
      when(mockSubscriptionStore.isSubscriptionLoading).thenReturn(true);

      await tester.pumpWidget(buildHarness());
      await tester.pump();

      expect(capturedState!.onToggle, isNotNull);
    });

    testWidgets('location selected (not loading, not connected) → MainIpCardLocationSelected', (
      tester,
    ) async {
      when(mockVpnStore.isConnected).thenReturn(false);
      when(mockConnectionDisplayStore.isLoading).thenReturn(false);
      when(mockConnectionDisplayStore.displayLocation).thenReturn(testLocation);
      when(mockConnectionDisplayStore.isLocationAvailable).thenReturn(true);

      await tester.pumpWidget(buildHarness());
      await tester.pump();

      expect(capturedState, isNotNull);
      expect(capturedState!.status, isA<MainIpCardLocationSelected>());
    });

    testWidgets(
      'child location selected → MainIpCardLocationSelected shows the child name, not the country',
      (tester) async {
        const usCountry = VPNLocation(
          id: 'US',
          ipType: IPType.residential,
          translations: {'en': 'United States'},
          countryCode: 'US',
        );
        const california = VPNLocation(
          id: 'california',
          ipType: IPType.residential,
          translations: {'en': 'California'},
          countryCode: 'US',
        );
        when(mockVpnStore.isConnected).thenReturn(false);
        when(mockConnectionDisplayStore.isLoading).thenReturn(false);
        when(mockConnectionDisplayStore.displayLocation).thenReturn(california);
        when(mockConnectionDisplayStore.parentLocation).thenReturn(usCountry);
        when(mockConnectionDisplayStore.isLocationAvailable).thenReturn(true);
        when(mockLocationsStore.findParent(any)).thenReturn(usCountry);

        await tester.pumpWidget(buildHarness());
        await tester.pump();

        final status = capturedState!.status;
        expect(status, isA<MainIpCardLocationSelected>());
        expect((status as MainIpCardLocationSelected).country, 'California');
      },
    );

    testWidgets(
      'child location connecting → MainIpCardConnecting shows the child name, not the country',
      (tester) async {
        const usCountry = VPNLocation(
          id: 'US',
          ipType: IPType.residential,
          translations: {'en': 'United States'},
          countryCode: 'US',
        );
        const california = VPNLocation(
          id: 'california',
          ipType: IPType.residential,
          translations: {'en': 'California'},
          countryCode: 'US',
        );
        when(mockVpnStore.isConnected).thenReturn(false);
        when(mockConnectionDisplayStore.isLoading).thenReturn(true);
        when(mockConnectionDisplayStore.displayLocation).thenReturn(california);
        when(mockConnectionDisplayStore.parentLocation).thenReturn(usCountry);
        when(mockConnectionDisplayStore.isLocationAvailable).thenReturn(true);
        when(mockLocationsStore.findParent(any)).thenReturn(usCountry);

        await tester.pumpWidget(buildHarness());
        await tester.pump();

        final status = capturedState!.status;
        expect(status, isA<MainIpCardConnecting>());
        expect((status as MainIpCardConnecting).country, 'California');
      },
    );

    testWidgets('connectingLabel is "Disconnecting" while a teardown is in flight', (tester) async {
      when(mockVpnStore.isDisconnecting).thenReturn(true);

      await tester.pumpWidget(buildHarness());
      await tester.pump();

      expect(capturedState, isNotNull);
      expect(capturedState!.connectingLabel.toLowerCase(), contains('disconnecting'));
    });

    testWidgets("a teardown past the tunnel's own status still reads as disconnecting", (
      tester,
    ) async {
      // The tunnel reports `disconnected` before the API notification finishes,
      // so the card stayed loading while the label flipped to "Connecting".
      when(mockVpnStore.vpnStatus).thenReturn(VpnConnectionStatus.disconnected);
      when(mockVpnStore.isDisconnecting).thenReturn(true);
      when(mockConnectionDisplayStore.isLoading).thenReturn(true);
      when(mockConnectionDisplayStore.displayLocation).thenReturn(testLocation);
      when(mockConnectionDisplayStore.isLocationAvailable).thenReturn(true);

      await tester.pumpWidget(buildHarness());
      await tester.pump();

      expect(capturedState!.status, isA<MainIpCardConnecting>());
      expect(capturedState!.connectingLabel.toLowerCase(), contains('disconnecting'));
    });

    testWidgets('a live tunnel keeps Disconnect even when the selection is gated', (tester) async {
      // Relabelling the card's only button "Upgrade" would strand a connected
      // user whose pending selection happens to be plan-gated.
      const gatedCity = VPNLocation(
        id: 'Berlin',
        ipType: IPType.datacenter,
        translations: {'en': 'Berlin'},
        countryCode: 'DE',
      );
      when(mockConnectionDisplayStore.displayLocation).thenReturn(gatedCity);
      when(mockConnectionDisplayStore.isLocationAvailable).thenReturn(true);
      when(mockSubscriptionStore.cityLevelAllowed).thenReturn(false);
      when(mockVpnStore.isConnected).thenReturn(true);

      await tester.pumpWidget(buildHarness());
      await tester.pump();

      expect(capturedState, isNotNull);
      expect(capturedState!.disconnectLabel.toLowerCase(), contains('disconnect'));
    });

    testWidgets('an unresolved plan never relabels the button Upgrade', (tester) async {
      // A config that failed to load leaves the plan unknown, not restrictive.
      const gatedCity = VPNLocation(
        id: 'Berlin',
        ipType: IPType.datacenter,
        translations: {'en': 'Berlin'},
        countryCode: 'DE',
      );
      when(mockConnectionDisplayStore.displayLocation).thenReturn(gatedCity);
      when(mockConnectionDisplayStore.isLocationAvailable).thenReturn(true);
      when(mockSubscriptionStore.cityLevelAllowed).thenReturn(false);
      when(mockSubscriptionStore.hasResolvedPlan).thenReturn(false);

      await tester.pumpWidget(buildHarness());
      await tester.pump();

      expect(capturedState, isNotNull);
      expect(capturedState!.connectLabel.toLowerCase(), isNot(contains('upgrade')));
    });

    testWidgets(
      'onToggle is handleUpgradePlan for residential location without residentialIPsAllowed',
      (tester) async {
        const residentialLocation = VPNLocation(
          id: 'DE-RES',
          ipType: IPType.residential,
          translations: {'en': 'Germany Residential'},
          countryCode: 'DE',
        );
        when(mockConnectionDisplayStore.displayLocation).thenReturn(residentialLocation);
        when(mockConnectionDisplayStore.isLocationAvailable).thenReturn(true);
        when(mockSubscriptionStore.residentialIPsAllowed).thenReturn(false);

        await tester.pumpWidget(buildHarness());
        await tester.pump();

        expect(capturedState, isNotNull);
        // onToggle should be non-null (upgrade callback), not null (loading guard)
        expect(capturedState!.onToggle, isNotNull);
      },
    );

    group('an unavailable city', () {
      const berlin = VPNLocation(
        id: 'berlin',
        ipType: IPType.datacenter,
        translations: {'en': 'berlin'},
        countryCode: 'DE',
      );
      const hamburg = VPNLocation(
        id: 'hamburg',
        ipType: IPType.datacenter,
        translations: {'en': 'hamburg'},
        countryCode: 'DE',
      );

      setUp(() {
        when(mockSubscriptionStore.cityLevelAllowed).thenReturn(true);
        when(mockUnavailableLocationsStore.unavailableLocations).thenReturn({berlin});
        when(mockConnectionDisplayStore.displayLocation).thenReturn(berlin);
        when(mockConnectionDisplayStore.parentLocation).thenReturn(testLocation);
        when(mockConnectionDisplayStore.isLocationAvailable).thenReturn(false);
      });

      Future<ConnectionTileState> pumpState(WidgetTester tester) async {
        await tester.pumpWidget(buildHarness());
        await tester.pump();
        return capturedState!;
      }

      void offer(VPNLocation location) {
        when(mockConnectionDisplayStore.offeredLocation).thenReturn(location);
        when(mockConnectionDisplayStore.targetLocation).thenReturn(location);
      }

      testWidgets('names it and the city it offers, and connects to that one', (tester) async {
        offer(hamburg);
        final state = await pumpState(tester);

        expect(state.status, isA<MainIpCardNotConnected>());
        expect(state.noConnectionTitle, 'Berlin is not available');
        expect(state.noConnectionDescription, S.current.cityUnavailableSubtitle);
        expect(state.connectLabel, 'Connect to Hamburg');

        state.onToggle!();
        await tester.pump();
        verify(mockVpnStore.manageConnection(location: hamburg)).called(1);
      });

      for (final picked in [berlin, null]) {
        testWidgets('picks the offered city on tap, in place of ${picked?.id}', (tester) async {
          when(mockSelectedLocationStore.value).thenReturn(picked);
          offer(hamburg);
          final state = await pumpState(tester);
          verifyNever(mockSelectedLocationStore.value = any);

          state.onToggle!();
          await tester.pump();
          verify(mockSelectedLocationStore.value = hamburg).called(1);
        });
      }

      testWidgets('without an offer reads as before', (tester) async {
        when(mockConnectionDisplayStore.targetLocation).thenReturn(testLocation);
        final state = await pumpState(tester);

        expect(state.noConnectionTitle, 'Berlin is not available');
        expect(state.noConnectionDescription, S.current.locationUnavailableSubtitle);
        expect(state.connectLabel, 'Connect to nearest IP');
      });

      for (final (offered, label) in [
        (hamburg, 'Switch to Hamburg'),
        (null, 'Connect to nearest IP'),
      ]) {
        testWidgets('picked while connected elsewhere shows "$label"', (tester) async {
          const france = VPNLocation(
            id: 'FR',
            ipType: IPType.datacenter,
            translations: {'en': 'france'},
            countryCode: 'FR',
          );
          when(mockVpnStore.isConnected).thenReturn(true);
          when(mockVpnStore.location).thenReturn(france);
          when(mockSelectedLocationStore.value).thenReturn(berlin);
          when(mockConnectionDisplayStore.hasDifferentSelection).thenReturn(true);
          if (offered != null) {
            offer(offered);
          }
          final status = (await pumpState(tester)).status as MainIpCardNewIpPreview;

          expect(status.country, 'France');
          expect(status.previewCountry, 'Berlin');
          expect(status.switchLabel, label);
        });
      }
    });
  });
}

// ---------------------------------------------------------------------------
// Hook harness widget
// ---------------------------------------------------------------------------

class _HookHarness extends HookConsumerWidget {
  const _HookHarness({required this.onState});

  final void Function(ConnectionTileState) onState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = useConnectionTileState(ref);
    useEffect(() {
      onState(state);
      return null;
    }, []);
    return const SizedBox.shrink();
  }
}
