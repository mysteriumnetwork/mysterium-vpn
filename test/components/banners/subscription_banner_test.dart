import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mobx/mobx.dart' hide when;
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/components/components.dart';
import 'package:mysterium_vpn/generated/l10n.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';

import '../../support/test_localizations.dart';
import 'subscription_banner_test.mocks.dart';

@GenerateNiceMocks([MockSpec<SubscriptionStore>()])
void main() {
  late MockSubscriptionStore subscriptionStore;

  setUp(() {
    subscriptionStore = MockSubscriptionStore();
    when(subscriptionStore.loadStatus).thenReturn(FutureStatus.fulfilled);
    when(subscriptionStore.refreshAll()).thenAnswer((_) async {});
  });

  Future<void> pumpBanner(WidgetTester tester) => tester.pumpWidget(
    ProviderScope(
      overrides: [subscriptionStorePOD.overrideWithValue(subscriptionStore)],
      child: MaterialApp(
        theme: DesignSystem.lightTheme,
        locale: testLocale,
        localizationsDelegates: testLocalizationsDelegates,
        supportedLocales: testSupportedLocales,
        home: const Scaffold(body: SubscriptionBanner()),
      ),
    ),
  );

  testWidgets('offers a retry when the plan failed to load', (tester) async {
    when(subscriptionStore.loadStatus).thenReturn(FutureStatus.rejected);

    await pumpBanner(tester);

    expect(find.text(S.current.checkSubsStatusFailedTitle), findsOneWidget);
    expect(find.text(S.current.retryBtn), findsOneWidget);
  });

  testWidgets('retry reloads the subscription and its config', (tester) async {
    when(subscriptionStore.loadStatus).thenReturn(FutureStatus.rejected);
    await pumpBanner(tester);

    await tester.tap(find.text(S.current.retryBtn));
    await tester.pump();

    verify(subscriptionStore.refreshAll()).called(1);
  });

  testWidgets('a retry that fails again is not reported as an error', (tester) async {
    when(subscriptionStore.loadStatus).thenReturn(FutureStatus.rejected);
    when(subscriptionStore.refreshAll()).thenAnswer((_) => Future.error(Exception('offline')));
    await pumpBanner(tester);

    await tester.tap(find.text(S.current.retryBtn));
    await tester.pump();

    expect(tester.takeException(), isNull);
  });

  testWidgets('shows progress while the plan is loading', (tester) async {
    when(subscriptionStore.loadStatus).thenReturn(FutureStatus.pending);

    await pumpBanner(tester);

    expect(find.text(S.current.checkSubsStatusTitle), findsOneWidget);
    expect(find.text(S.current.retryBtn), findsNothing);
  });

  testWidgets('offers the subscribe action once everything has loaded', (tester) async {
    await pumpBanner(tester);

    expect(find.text(S.current.noSubscriptionTitle), findsOneWidget);
    expect(find.text(S.current.retryBtn), findsNothing);
  });
}
