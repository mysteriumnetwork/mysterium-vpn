import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/components/banners/too_many_connections_banner.dart';
import 'package:mysterium_vpn/generated/l10n.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';

import '../../support/mocks.dart';
import '../../support/test_localizations.dart';
import '../../support/vpn_store_stubs.dart';

void main() {
  testWidgets('its reconnect is logged as started from a banner', (tester) async {
    final vpnStore = MockVpnStore();
    when(vpnStore.isConnected).thenReturn(false);
    vpnStore.stubToggleAction(ConnectionAction.connect);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          vpnStorePOD.overrideWithValue(vpnStore),
          analyticsStorePOD.overrideWithValue(MockAnalyticsStore()),
          connectionsLimitStorePOD.overrideWithValue(MockConnectionsLimitStore()),
        ],
        child: MaterialApp(
          theme: DesignSystem.lightTheme,
          locale: testLocale,
          localizationsDelegates: testLocalizationsDelegates,
          supportedLocales: testSupportedLocales,
          home: const Scaffold(body: TooManyConnectionsBanner()),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text(S.current.tooManyConnectionsBannerCTAReconnect));
    await tester.pump();

    verify(vpnStore.manageConnection(source: ConnectSource.banner)).called(1);
  });
}
