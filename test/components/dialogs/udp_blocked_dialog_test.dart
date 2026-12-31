import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/components/dialogs/dialogs.dart';
import 'package:mysterium_vpn/generated/l10n.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';

import '../../support/test_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Opens the dialog and exposes whatever it resolves to through [result].
  Future<List<bool>> openDialog(
    WidgetTester tester, {
    ProtocolType protocol = ProtocolType.vless,
  }) async {
    final result = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: DesignSystem.lightTheme,
        locale: testLocale,
        localizationsDelegates: testLocalizationsDelegates,
        supportedLocales: testSupportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () async =>
                  result.add(await showUdpBlockedDialog(ctx, protocol: protocol)),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return result;
  }

  testWidgets('explains the block and offers both actions', (tester) async {
    await openDialog(tester);

    expect(find.text(S.current.udpBlockedTitle), findsOneWidget);
    expect(find.textContaining('VLESS connects in a different way'), findsOneWidget);
    expect(find.text('Switch to VLESS'), findsOneWidget);
    expect(find.text(S.current.notNowBtn), findsOneWidget);
  });

  testWidgets('names the protocol it was given', (tester) async {
    await openDialog(tester, protocol: ProtocolType.openvpn);

    expect(find.textContaining('OpenVPN connects in a different way'), findsOneWidget);
    expect(find.text('Switch to OpenVPN'), findsOneWidget);
    expect(find.textContaining('VLESS'), findsNothing);
  });

  testWidgets('confirming resolves true', (tester) async {
    final result = await openDialog(tester);

    await tester.tap(find.text('Switch to VLESS'));
    await tester.pumpAndSettle();

    expect(result, [true]);
  });

  testWidgets('dismissing resolves false', (tester) async {
    final result = await openDialog(tester);

    await tester.tap(find.text(S.current.notNowBtn));
    await tester.pumpAndSettle();

    expect(result, [false]);
  });
}
