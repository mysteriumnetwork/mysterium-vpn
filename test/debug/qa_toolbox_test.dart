import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/debug/qa_toolbox.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:mysterium_vpn/stores/tunnel_switch_faults.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';

import 'qa_toolbox_test.mocks.dart';

@GenerateNiceMocks([
  MockSpec<VpnStore>(),
  MockSpec<BannersStore>(),
  MockSpec<RecentLocationsStore>(),
  MockSpec<ConnectionsLimitStore>(),
  MockSpec<UserPreferencesStore>(),
  MockSpec<LocationsStore>(),
])
void main() {
  late MockVpnStore vpnStore;

  /// Stands in for the store's own, so the row is read through a real observable.
  late TunnelSwitchFaults faults;

  Future<void> openConnectionSection(WidgetTester tester) async {
    vpnStore = MockVpnStore();
    faults = TunnelSwitchFaults();
    when(vpnStore.armedSwitchFault).thenAnswer((_) => faults.armed);
    when(vpnStore.armSwitchFault(any)).thenAnswer(
      (invocation) => faults.arm(invocation.positionalArguments.first as TunnelSwitchFault?),
    );
    tester.view.physicalSize = const Size(1200, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          vpnStorePOD.overrideWithValue(vpnStore),
          bannersStorePOD.overrideWithValue(MockBannersStore()),
          recentLocationsStorePOD.overrideWithValue(MockRecentLocationsStore()),
          connectionsLimitStorePOD.overrideWithValue(MockConnectionsLimitStore()),
          userPreferencesStorePOD.overrideWithValue(MockUserPreferencesStore()),
          locationsStorePOD.overrideWithValue(MockLocationsStore()),
        ],
        child: MaterialApp(
          theme: DesignSystem.lightTheme,
          home: const Scaffold(body: SingleChildScrollView(child: QAToolbox())),
        ),
      ),
    );
    await tester.tap(find.text('VPN & Connection'));
    await tester.pumpAndSettle();
  }

  group('tunnel switch faults', () {
    testWidgets('starts with no fault armed', (tester) async {
      await openConnectionSection(tester);
      expect(find.textContaining('Armed: none'), findsOneWidget);
    });

    testWidgets('offers every fault', (tester) async {
      await openConnectionSection(tester);
      for (final label in [
        'No answer',
        'Censored',
        'Drop tunnel',
        'Fail after answer',
        'Connect hangs',
      ]) {
        expect(find.text(label), findsOneWidget);
      }
    });

    testWidgets('arms the fault that is pressed and names it', (tester) async {
      await openConnectionSection(tester);
      await tester.tap(find.text('No answer'));
      await tester.pump();
      verify(vpnStore.armSwitchFault(TunnelSwitchFault.noAnswer)).called(1);
      expect(find.textContaining('Armed: No answer'), findsOneWidget);
    });

    testWidgets('clears the armed fault', (tester) async {
      await openConnectionSection(tester);
      faults.arm(TunnelSwitchFault.censored);
      await tester.pump();
      expect(find.textContaining('Armed: Censored'), findsOneWidget);
      await tester.tap(find.text('Clear').last);
      await tester.pump();
      verify(vpnStore.armSwitchFault(null)).called(1);
      expect(find.textContaining('Armed: none'), findsOneWidget);
    });

    testWidgets('forgets the tunnel without arming anything', (tester) async {
      await openConnectionSection(tester);
      await tester.tap(find.text('Forget tunnel'));
      await tester.pump();
      verify(vpnStore.forgetRunningTunnel()).called(1);
      verifyNever(vpnStore.armSwitchFault(any));
    });
  });
}
