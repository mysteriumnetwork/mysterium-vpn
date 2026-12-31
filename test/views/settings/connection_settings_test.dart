import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mobx/mobx.dart' hide when;
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/constants/constants.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
import 'package:mysterium_vpn/generated/l10n.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/views/settings/connection_settings.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';

import '../../support/mocks.dart';
import '../../support/test_localizations.dart';
import '../../support/vpn_store_stubs.dart';

void main() {
  late MockVpnStore vpnStore;
  late MockRefreshIPStore refreshIPStore;
  late MockDNSStore dnsStore;
  late MockAuthSessionStore authSessionStore;

  setUp(() {
    vpnStore = MockVpnStore()..stubToggleAction(ConnectionAction.connect);
    refreshIPStore = MockRefreshIPStore();
    dnsStore = MockDNSStore();
    authSessionStore = MockAuthSessionStore();

    when(vpnStore.isConnected).thenReturn(true);
    when(refreshIPStore.refreshIPFuture).thenAnswer((_) => ObservableFuture.value(false));
    when(dnsStore.hideMalwareContentBlocker).thenReturn(true);
    when(dnsStore.hideNotSafeContentBlocker).thenReturn(true);
    when(authSessionStore.isAuthenticated).thenReturn(true);
  });

  Widget harness(Widget body) => ProviderScope(
    overrides: [
      vpnStorePOD.overrideWithValue(vpnStore),
      refreshIPStorePOD.overrideWithValue(refreshIPStore),
      dnsStorePOD.overrideWithValue(dnsStore),
      authSessionStorePOD.overrideWithValue(authSessionStore),
      vpnProtocolStorePOD.overrideWithValue(MockVpnProtocolStore()),
      analyticsStorePOD.overrideWithValue(MockAnalyticsStore()),
      remoteConfigStorePOD.overrideWithValue(MockRemoteConfigStore()),
    ],
    child: MaterialApp(
      scaffoldMessengerKey: snackbarKey,
      theme: DesignSystem.lightTheme,
      locale: testLocale,
      localizationsDelegates: testLocalizationsDelegates,
      supportedLocales: testSupportedLocales,
      home: Scaffold(body: body),
    ),
  );

  Future<void> resetWhileConnected(WidgetTester tester) async {
    await tester.pumpWidget(harness(const ConnectionSettings()));
    await tester.tap(find.text(S.current.resetBtn));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.current.resetBtn).last);
    await tester.pumpAndSettle();
  }

  final reconnect = find.byIcon(Icons.refresh);

  testWidgets('the reset snackbar reconnects', (tester) async {
    await resetWhileConnected(tester);

    await tester.tap(reconnect);
    await tester.pump();

    verify(vpnStore.manageConnection(source: ConnectSource.banner)).called(1);
  });

  testWidgets('the reset snackbar reconnects after the page is closed', (tester) async {
    // On iOS and macOS a reset removes the tunnel, so the reconnect asks for permission again.
    var attempts = 0;
    when(vpnStore.manageConnection(source: ConnectSource.banner)).thenAnswer((_) async {
      if (++attempts == 1) {
        throw const TunnelSetupRequiredException();
      }
    });
    await resetWhileConnected(tester);
    await tester.pumpWidget(harness(const SizedBox()));

    await tester.tap(reconnect);
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.current.allowBtn));
    await tester.pumpAndSettle();

    verify(vpnStore.setupTunnel(trigger: anyNamed('trigger'))).called(1);
    verify(vpnStore.manageConnection(source: ConnectSource.banner)).called(2);
  });
}
