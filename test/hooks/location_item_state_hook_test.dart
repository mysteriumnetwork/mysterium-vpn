import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mobx/mobx.dart' hide when;
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/hooks/location_item_state_hook.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';

import '../support/test_localizations.dart';

import 'location_item_state_hook_test.mocks.dart';

@GenerateNiceMocks([
  MockSpec<VpnStore>(),
  MockSpec<SubscriptionStore>(),
  MockSpec<UnavailableLocationsStore>(),
  MockSpec<RemoteConfigStore>(),
  MockSpec<AuthSessionStore>(),
])
void main() {
  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  VPNLocation makeLocation({
    String id = 'DE',
    IPType ipType = IPType.datacenter,
    String countryCode = 'DE',
    bool isAvailable = true,
    List<VPNLocation>? children,
    int? nodeCount,
  }) => VPNLocation(
    id: id,
    ipType: ipType,
    translations: const {'en': 'Germany'},
    countryCode: countryCode,
    isAvailable: isAvailable,
    children: children,
    nodeCount: nodeCount ?? 10,
  );

  final activeSubscription = Subscription(active: true, expired: false, recurring: false);

  // State captured by _HookHarness — reset before each test.
  LocationItemState? capturedState;

  // Locations the hook asked to connect to, so gated rows can be told apart
  // from connectable ones.
  final tappedLocations = <VPNLocation>[];

  // Mocks — declared here, initialised in setUp.
  late MockVpnStore mockVpnStore;
  late VpnStore currentVpnStore;
  late MockSubscriptionStore mockSubscriptionStore;
  late MockUnavailableLocationsStore mockUnavailableLocationsStore;
  late MockRemoteConfigStore mockRemoteConfigStore;
  late MockAuthSessionStore mockAuthSessionStore;

  setUp(() {
    capturedState = null;
    tappedLocations.clear();

    mockVpnStore = MockVpnStore();
    currentVpnStore = mockVpnStore;
    mockSubscriptionStore = MockSubscriptionStore();
    mockUnavailableLocationsStore = MockUnavailableLocationsStore();
    mockRemoteConfigStore = MockRemoteConfigStore();
    mockAuthSessionStore = MockAuthSessionStore();
    when(mockAuthSessionStore.status).thenReturn(AuthStatus.authenticated);
    when(mockAuthSessionStore.isAuthenticated).thenReturn(true);

    // Default stubs — individual tests may override these.
    when(mockVpnStore.isConnected).thenReturn(false);
    when(mockVpnStore.isLoading).thenReturn(false);
    when(mockVpnStore.location).thenReturn(null);
    when(mockVpnStore.connectingLocation).thenReturn(null);

    when(mockSubscriptionStore.subscriptionFuture)
        .thenAnswer((_) => ObservableFuture.value(activeSubscription));

    when(mockSubscriptionStore.residentialIPsAllowed).thenReturn(true);
    when(mockSubscriptionStore.cityLevelAllowed).thenReturn(true);
    when(mockSubscriptionStore.hasResolvedPlan).thenReturn(true);

    when(mockUnavailableLocationsStore.unavailableLocations).thenReturn(const <VPNLocation>{});

    when(mockRemoteConfigStore.showCitiesAndStates).thenReturn(false);
    // Invoking a gated row's callback enters the upgrade flow; keep it inert.
    when(mockRemoteConfigStore.upgradeSubscriptionPage).thenReturn('https://example.test/upgrade');
    when(mockRemoteConfigStore.gatewaysSupportingUpgrade).thenReturn(const <String>{});
    when(mockAuthSessionStore.accessTokenFuture).thenAnswer((_) => ObservableFuture.value(null));
    when(mockRemoteConfigStore.countriesWithStates).thenReturn(const <String>{});
  });

  // ---------------------------------------------------------------------------
  // Harness widget
  // ---------------------------------------------------------------------------

  Widget buildHarness(VPNLocation location) => ProviderScope(
    overrides: [
      vpnStorePOD.overrideWith((_) => currentVpnStore),
      subscriptionStorePOD.overrideWithValue(mockSubscriptionStore),
      unavailableLocationsStorePOD.overrideWithValue(mockUnavailableLocationsStore),
      remoteConfigStorePOD.overrideWithValue(mockRemoteConfigStore),
      authSessionStorePOD.overrideWithValue(mockAuthSessionStore),
    ],
    child: MaterialApp(
      locale: testLocale,
      localizationsDelegates: testLocalizationsDelegates,
      supportedLocales: testSupportedLocales,
      home: Consumer(
        builder: (ctx, ref, _) => _HookHarness(
          location: location,
          onTap: tappedLocations.add,
          onState: (state) => capturedState = state,
        ),
      ),
    ),
  );

  // ---------------------------------------------------------------------------
  // Test cases
  // ---------------------------------------------------------------------------

  group('useLocationItemState', () {
    testWidgets('idle for available datacenter location', (tester) async {
      final location = makeLocation();

      await tester.pumpWidget(buildHarness(location));
      await tester.pump();

      expect(capturedState, isNotNull);
      expect(capturedState!.countryStatus, IpCardStatus.idle);
      capturedState!.onConnect!();
      expect(tappedLocations, [location]);
    });

    testWidgets('connected for matching location', (tester) async {
      final location = makeLocation();

      when(mockVpnStore.isConnected).thenReturn(true);
      when(mockVpnStore.location).thenReturn(location);

      await tester.pumpWidget(buildHarness(location));
      await tester.pump();

      expect(capturedState, isNotNull);
      expect(capturedState!.countryStatus, IpCardStatus.connected);
    });

    testWidgets('follows a VpnStore rebuilt on logout', (tester) async {
      final location = makeLocation();
      when(mockVpnStore.isConnected).thenReturn(true);
      when(mockVpnStore.location).thenReturn(location);
      await tester.pumpWidget(buildHarness(location));
      await tester.pump();
      expect(capturedState!.countryStatus, IpCardStatus.connected);

      final rebuilt = MockVpnStore();
      when(rebuilt.isConnected).thenReturn(false);
      when(rebuilt.isLoading).thenReturn(false);
      currentVpnStore = rebuilt;
      ProviderScope.containerOf(tester.element(find.byType(_HookHarness))).invalidate(vpnStorePOD);
      await tester.pump();
      await tester.pump();

      expect(capturedState!.countryStatus, IpCardStatus.idle);
    });

    testWidgets('disabled for unavailable location', (tester) async {
      final location = makeLocation();

      when(mockUnavailableLocationsStore.unavailableLocations).thenReturn({location});

      await tester.pumpWidget(buildHarness(location));
      await tester.pump();

      expect(capturedState, isNotNull);
      expect(capturedState!.countryStatus, IpCardStatus.disabled);
    });

    testWidgets('residential location without permission routes to upgrade, not connect', (
      tester,
    ) async {
      final location = makeLocation(ipType: IPType.residential);

      when(mockSubscriptionStore.residentialIPsAllowed).thenReturn(false);

      await tester.pumpWidget(buildHarness(location));
      await tester.pump();

      expect(capturedState, isNotNull);
      // unsupportedByPlan maps to idle in countryStatus, and stays tappable —
      // onConnect routes to the upgrade flow (covered by location_mode_test).
      expect(capturedState!.countryStatus, IpCardStatus.idle);
      expect(capturedState!.onConnect, isNotNull);
    });

    testWidgets('no children results in empty items list', (tester) async {
      // Location with no children (children == null)
      final location = makeLocation();

      await tester.pumpWidget(buildHarness(location));
      await tester.pump();

      expect(capturedState, isNotNull);
      expect(capturedState!.items, isEmpty);
    });

    testWidgets('items built for location with two children when showCitiesAndStates is true', (
      tester,
    ) async {
      final child1 = makeLocation(id: 'Berlin', nodeCount: 5);
      final child2 = makeLocation(id: 'Munich', nodeCount: 3);
      final location = makeLocation(children: [child1, child2]);

      when(mockRemoteConfigStore.showCitiesAndStates).thenReturn(true);

      await tester.pumpWidget(buildHarness(location));
      await tester.pump();

      expect(capturedState, isNotNull);
      expect(capturedState!.items.length, 2);
    });

    testWidgets('city rows stay tappable and undimmed when cityLevelAllowed is false', (
      tester,
    ) async {
      final child = makeLocation(id: 'Berlin', nodeCount: 5);
      final location = makeLocation(children: [child]);

      when(mockRemoteConfigStore.showCitiesAndStates).thenReturn(true);
      when(mockSubscriptionStore.cityLevelAllowed).thenReturn(false);

      await tester.pumpWidget(buildHarness(location));
      await tester.pump();

      expect(capturedState, isNotNull);
      expect(capturedState!.items.single.status, IpCardStatus.idle);
      // Tappable, but routed to the upgrade flow instead of to connect.
      expect(capturedState!.items.single.onTap, isNotNull);
      capturedState!.items.single.onTap!();
      expect(tappedLocations, isEmpty);
      // The country itself is not gated by city-level access, so it still connects.
      expect(capturedState!.countryStatus, IpCardStatus.idle);
      capturedState!.onConnect!();
      expect(tappedLocations, [location]);
    });

    testWidgets('updates from disabled to idle when isAvailable changes to true', (tester) async {
      final unavailableLocation = makeLocation(isAvailable: false);

      await tester.pumpWidget(buildHarness(unavailableLocation));
      await tester.pump();

      expect(capturedState, isNotNull);
      expect(capturedState!.countryStatus, IpCardStatus.disabled);

      // Same identity (id/ipType/countryCode) but isAvailable changed to true.
      final availableLocation = makeLocation();

      await tester.pumpWidget(buildHarness(availableLocation));
      await tester.pump();

      expect(capturedState, isNotNull);
      expect(capturedState!.countryStatus, IpCardStatus.idle);
    });
  });
}

// ---------------------------------------------------------------------------
// Hook harness widget
// ---------------------------------------------------------------------------

class _HookHarness extends HookConsumerWidget {
  const _HookHarness({required this.location, required this.onTap, required this.onState});

  final VPNLocation location;
  final void Function(VPNLocation) onTap;
  final void Function(LocationItemState) onState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = useLocationItemState(location: location, onTap: onTap, ref: ref);
    // Schedule the callback after the build frame to avoid calling setState
    // inside build.
    useEffect(() {
      onState(state);
      return null;
    }, [state]);
    return const SizedBox.shrink();
  }
}
