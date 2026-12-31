import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/constants/constants.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/generated/l10n.dart';
import 'package:mysterium_vpn/providers/service_providers.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/views/home/home_banner.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';

import '../../support/mocks.dart';
import '../../support/test_localizations.dart';

void main() {
  late MockVpnStore vpnStore;

  setUp(() => vpnStore = MockVpnStore());

  /// Through [HomeBanner], which picks the widget for the banner to show.
  Future<void> pumpBanner(WidgetTester tester) {
    final bannersStore = MockBannersStore();
    when(bannersStore.mainBanner).thenReturn(BannerType.sessionEnded);
    return tester.pumpWidget(
      ProviderScope(
        overrides: [
          bannersStorePOD.overrideWithValue(bannersStore),
          vpnStorePOD.overrideWithValue(vpnStore),
          loggerPOD.overrideWithValue(MockTalker()),
        ],
        child: MaterialApp(
          scaffoldMessengerKey: snackbarKey,
          theme: DesignSystem.lightTheme,
          locale: testLocale,
          localizationsDelegates: testLocalizationsDelegates,
          supportedLocales: testSupportedLocales,
          home: const Scaffold(body: HomeBanner()),
        ),
      ),
    );
  }

  final reconnect = find.text(S.current.tooManyConnectionsBannerCTAReconnect);

  testWidgets('reconnects the session', (tester) async {
    when(vpnStore.reconnectSession(source: ConnectSource.banner)).thenAnswer((_) async {});
    await pumpBanner(tester);
    expect(find.text(S.current.tooManyConnectionsBannerTitle), findsOneWidget);

    await tester.tap(reconnect);
    await tester.pump();

    verify(vpnStore.reconnectSession(source: ConnectSource.banner)).called(1);
    expect(find.text(S.current.somethingWentWrong), findsNothing);
  });

  testWidgets('says so when the reconnect fails', (tester) async {
    when(vpnStore.reconnectSession(source: ConnectSource.banner))
        .thenAnswer((_) => Future.error(Exception('refused')));
    await pumpBanner(tester);

    await tester.tap(reconnect);
    await tester.pump();
    await tester.pump();

    expect(find.text(S.current.somethingWentWrong), findsOneWidget);
  });
}
