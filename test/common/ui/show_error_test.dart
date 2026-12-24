import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
import 'package:mysterium_vpn/common/ui/ui.dart';
import 'package:mysterium_vpn/generated/l10n.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';

import '../../support/test_localizations.dart';

void main() {
  Future<void> showOnTap(WidgetTester tester, Object? error) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: DesignSystem.lightTheme,
        locale: testLocale,
        localizationsDelegates: testLocalizationsDelegates,
        supportedLocales: testSupportedLocales,
        home: ModalMessengerScope(
          child: Scaffold(
            body: TextButton(onPressed: () => showError(error), child: const Text('trigger')),
          ),
        ),
      ),
    );
    await tester.tap(find.text('trigger'));
    await tester.pumpAndSettle();
  }

  testWidgets('describes an API failure, not its log text', (tester) async {
    await showOnTap(
      tester,
      ApiException(
        RequestOptions(),
        'No internet connection',
        code: 0,
        kind: ApiErrorKind.offline,
        identifier: 'x',
        endpoint: '/x',
        severity: ExceptionSeverity.low,
      ),
    );

    expect(find.text(S.current.tunnelNoNetwork), findsOneWidget);
  });

  testWidgets('shows text as is and falls back without an error', (tester) async {
    await showOnTap(tester, 'Plain text');
    expect(find.text('Plain text'), findsOneWidget);

    await showOnTap(tester, null);
    expect(find.text(S.current.somethingWentWrong), findsOneWidget);
  });
}
