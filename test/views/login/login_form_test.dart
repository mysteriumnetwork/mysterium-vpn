import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mobx/mobx.dart' hide when;
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/ui/keys.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/views/login/login_form.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';

import '../../support/mocks.dart';
import '../../support/test_localizations.dart';

void main() {
  Widget harness() {
    final authStore = MockAuthStore();
    when(authStore.signInFeature).thenAnswer((_) => ObservableFuture.value(null));
    return ProviderScope(
      overrides: [
        authStorePOD.overrideWithValue(authStore),
        analyticsStorePOD.overrideWithValue(MockAnalyticsStore()),
      ],
      child: MaterialApp(
        theme: DesignSystem.lightTheme,
        locale: testLocale,
        localizationsDelegates: testLocalizationsDelegates,
        supportedLocales: testSupportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(supportsShowingSystemContextMenu: true),
          child: child!,
        ),
        home: const Scaffold(body: SignInForm()),
      ),
    );
  }

  testWidgets('the email field opens the native text menu', (tester) async {
    await tester.pumpWidget(harness());
    await tester.tap(find.byKey(K.loginEmailField));
    tester.state<EditableTextState>(find.byType(EditableText)).showToolbar();
    await tester.pump();

    expect(find.byType(SystemContextMenu), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}
