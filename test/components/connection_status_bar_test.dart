import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/components/connection_status_bar.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';

import '../support/test_localizations.dart';
import 'connection_status_bar_test.mocks.dart';

@GenerateNiceMocks([MockSpec<VpnStore>()])
void main() {
  MockVpnStore storeWith(VpnConnectionStatus status) {
    final store = MockVpnStore();
    when(store.vpnStatus).thenReturn(status);
    return store;
  }

  BarStatus shownStatus(WidgetTester tester) =>
      tester.widget<ConnectionBar>(find.byType(ConnectionBar)).status;

  testWidgets('follows the VpnStore that replaces a disposed one', (tester) async {
    VpnStore current = storeWith(VpnConnectionStatus.connected);
    final container = ProviderContainer(overrides: [vpnStorePOD.overrideWith((_) => current)]);
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: DesignSystem.lightTheme,
          locale: testLocale,
          localizationsDelegates: testLocalizationsDelegates,
          supportedLocales: testSupportedLocales,
          home: const Scaffold(body: ConnectionStatusBar()),
        ),
      ),
    );
    expect(shownStatus(tester), BarStatus.connected);

    current = storeWith(VpnConnectionStatus.disconnected);
    container.invalidate(vpnStorePOD);
    await tester.pump();

    expect(shownStatus(tester), BarStatus.disconnected);
  });
}
