import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mysterium_vpn/components/components.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';

import '../support/test_localizations.dart';

void main() {
  Widget host(Widget child) => MaterialApp(
    theme: DesignSystem.lightTheme,
    locale: testLocale,
    localizationsDelegates: testLocalizationsDelegates,
    supportedLocales: testSupportedLocales,
    home: Scaffold(body: child),
  );

  testWidgets('a retry that fails after the widget is gone is not thrown', (tester) async {
    // The Products tab swaps this out for a loader as soon as the retry starts.
    final retry = Completer<void>();
    await tester.pumpWidget(host(RetryOnErrorWidget(error: 'failed', onRetry: () => retry.future)));

    await tester.tap(find.byType(ButtonPrimary));
    await tester.pumpWidget(host(const SizedBox.shrink()));
    retry.completeError(Exception('again'));
    await tester.pump();

    expect(tester.takeException(), isNull);
  });

  testWidgets('a retry that fails while mounted is not thrown', (tester) async {
    await tester.pumpWidget(
      host(RetryOnErrorWidget(error: 'failed', onRetry: () => Future.error(Exception('again')))),
    );

    await tester.tap(find.byType(ButtonPrimary));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('failed'), findsOneWidget);
  });
}
