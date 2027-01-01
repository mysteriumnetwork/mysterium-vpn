import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mobx/mobx.dart' hide when;
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/constants/constants.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/ui/keys.dart';
import 'package:mysterium_vpn/generated/l10n.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/views/settings/diagnostics_view.dart';
import 'package:mysterium_vpn/views/settings/settings_desktop_left_panel.dart';
import 'package:mysterium_vpn/views/settings/settings_mobile_view.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';

import '../../support/fake_url_launcher.dart';
import '../../support/mocks.dart';
import '../../support/test_localizations.dart';

void main() {
  late MockDiagnosticsStore store;
  late MockAnalyticsStore analyticsStore;
  late MockRemoteConfigStore remoteConfigStore;
  late ObservableMap<DiagnosticCheck, DiagnosticResult?> results;
  late Observable<bool> isRunning;

  setUp(() {
    store = MockDiagnosticsStore();
    analyticsStore = MockAnalyticsStore();
    remoteConfigStore = MockRemoteConfigStore();
    results = ObservableMap.of({
      DiagnosticCheck.internet: const DiagnosticResult(
        DiagnosticFinding.internetUp,
        latency: Duration(milliseconds: 24),
      ),
    });
    isRunning = Observable(false);

    when(store.checks).thenAnswer((_) => results.keys.toList());
    when(store.resultOf(any))
        .thenAnswer((invocation) => results[invocation.positionalArguments.single]);
    when(store.isRunning).thenAnswer((_) => isRunning.value);
    when(store.status).thenReturn(DiagnosticStatus.passed);
    when(store.report()).thenReturn('the report');
  });

  Widget harness(Widget body) => ProviderScope(
    overrides: [
      diagnosticsStorePOD.overrideWithValue(store),
      analyticsStorePOD.overrideWithValue(analyticsStore),
      remoteConfigStorePOD.overrideWithValue(remoteConfigStore),
      authSessionStorePOD.overrideWithValue(MockAuthSessionStore()),
      subscriptionStorePOD.overrideWithValue(MockSubscriptionStore()),
      locationsQueryStorePOD.overrideWithValue(MockLocationsQueryStore()),
      mqttStorePOD.overrideWithValue(MockMqttStore()),
      newsCenterStorePOD.overrideWithValue(MockNewsCenterStore()),
      updateAvailableStorePOD.overrideWithValue(MockUpdateAvailableStore()),
      promotionalContentStorePOD.overrideWithValue(MockPromotionalContentStore()),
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

  Future<void> openPage(WidgetTester tester) async {
    await tester.pumpWidget(harness(const SingleChildScrollView(child: DiagnosticsView())));
    await tester.pump();
  }

  Finder rowOf(DiagnosticCheck check) =>
      find.widgetWithText(SettingsCard, diagnosticCheckLabel(check));

  Finder inRow(DiagnosticCheck check, Finder matching) =>
      find.descendant(of: rowOf(check), matching: matching);

  group('page', () {
    testWidgets('runs the checks when opened and again on demand', (tester) async {
      await openPage(tester);
      verify(store.run()).called(1);

      await tester.tap(find.text(S.current.diagnosticsRunAgainBtn));
      verify(store.run()).called(1);
    });

    testWidgets('runs the checks of a new store, as after a logout', (tester) async {
      await openPage(tester);
      final old = store;
      clearInteractions(old);

      store = MockDiagnosticsStore();
      when(store.checks).thenReturn([]);
      when(store.isRunning).thenReturn(false);
      when(store.status).thenReturn(DiagnosticStatus.passed);
      await openPage(tester);

      verify(store.run()).called(1);
      verifyNever(old.run());
    });

    testWidgets('shows a result with its latency', (tester) async {
      await openPage(tester);

      expect(find.text(S.current.diagnosticsAllGood), findsOneWidget);
      expect(find.text(S.current.diagnosticsNetworkSection), findsOneWidget);
      expect(find.text(S.current.diagnosticsAppSection), findsNothing);
      expect(
        inRow(DiagnosticCheck.internet, find.text(S.current.diagnosticsWorking)),
        findsOneWidget,
      );
      expect(inRow(DiagnosticCheck.internet, find.text('24 ms')), findsOneWidget);
    });

    testWidgets('waits for a check and then says what is wrong', (tester) async {
      runInAction(() {
        isRunning.value = true;
        results[DiagnosticCheck.udp] = null;
      });
      await openPage(tester);

      expect(find.text(S.current.diagnosticsRunning), findsOneWidget);
      expect(inRow(DiagnosticCheck.udp, find.byType(LoadingIndicator)), findsOneWidget);

      when(store.status).thenReturn(DiagnosticStatus.failed);
      runInAction(() {
        isRunning.value = false;
        results[DiagnosticCheck.udp] = const DiagnosticResult(DiagnosticFinding.udpBlocked);
      });
      await tester.pump();

      expect(find.text(S.current.diagnosticsIssuesFound), findsOneWidget);
      expect(inRow(DiagnosticCheck.udp, find.byType(LoadingIndicator)), findsNothing);
      expect(
        inRow(DiagnosticCheck.udp, find.text(S.current.diagnosticsUdpBlocked)),
        findsOneWidget,
      );
    });

    testWidgets('offers the update only when there is one', (tester) async {
      results[DiagnosticCheck.appVersion] = const DiagnosticResult(
        DiagnosticFinding.appVersionLatest,
      );
      await openPage(tester);
      expect(find.text(S.current.updateBtn), findsNothing);

      runInAction(
        () => results[DiagnosticCheck.appVersion] = const DiagnosticResult(
          DiagnosticFinding.appVersionOutdated,
        ),
      );
      await tester.pump();
      expect(inRow(DiagnosticCheck.appVersion, find.text(S.current.updateBtn)), findsOneWidget);
    });
  });

  group('support', () {
    late FakeUrlLauncher launcher;
    String? clipboard;

    setUp(() {
      launcher = installFakeUrlLauncher();
      clipboard = null;
      final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        ..setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            clipboard = (call.arguments as Map<Object?, Object?>)['text'] as String?;
          }
          return null;
        });
      addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));
    });

    testWidgets('copies the report', (tester) async {
      await openPage(tester);

      await tester.tap(find.text(S.current.diagnosticsCopyReportBtn));
      await tester.pumpAndSettle();

      expect(clipboard, 'the report');
      expect(find.text(S.current.diagnosticsReportCopied), findsOneWidget);
      expect(launcher.launchedUrl, isNull);
      verify(store.onReportCopied()).called(1);
    });

    testWidgets('copies the report on the way to support', (tester) async {
      await openPage(tester);

      await tester.tap(find.text(S.current.diagnosticsContactSupportBtn));
      await tester.pumpAndSettle();

      expect(clipboard, 'the report');
      expect(launcher.launchedUrl, 'https://help.mysteriumvpn.com/');
      verify(analyticsStore.logEvent(AnalyticsEvent.openSupport)).called(1);
    });

    testWidgets('has no report to give before the checks are done', (tester) async {
      isRunning = Observable(true);
      await openPage(tester);

      await tester.tap(find.text(S.current.diagnosticsCopyReportBtn), warnIfMissed: false);
      await tester.tap(find.text(S.current.diagnosticsContactSupportBtn), warnIfMissed: false);
      await tester.pump();

      expect(clipboard, isNull);
      expect(launcher.launchedUrl, isNull);
    });
  });

  group('every text fits a small phone', () {
    for (final locale in S.delegate.supportedLocales) {
      testWidgets('in $locale', (tester) async {
        await S.load(locale);
        addTearDown(() => S.load(testLocale));
        tester.view
          ..physicalSize = const Size(320, 4000)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        for (final finding in DiagnosticFinding.values) {
          runInAction(() {
            results.clear();
            for (final check in DiagnosticCheck.values) {
              results[check] = DiagnosticResult(
                finding,
                latency: const Duration(milliseconds: 20000),
              );
            }
          });
          await openPage(tester);
          expect(tester.takeException(), isNull, reason: finding.name);
          expect(
            find.text(diagnosticFindingMessage(finding)),
            findsAtLeast(DiagnosticCheck.values.length),
          );
        }
      });
    }
  });

  group('settings entry', () {
    final entry = find.text(S.current.diagnosticsLbl);

    for (final (name, view, width) in [
      ('mobile list', const SettingsMobileView(), 400.0),
      ('desktop panel', const SettingsDesktopLeftPanel(), 1400.0),
    ]) {
      testWidgets('of the $name opens the page once the flag is on', (tester) async {
        tester.view
          ..physicalSize = Size(width, 900)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        when(remoteConfigStore.diagnosticsEnabled).thenReturn(true);
        await tester.pumpWidget(harness(view));
        await tester.tap(entry);
        await tester.pump();

        final tabsStore = ProviderScope.containerOf(tester.element(find.byWidget(view)))
            .read(homeTabsStorePOD);
        expect(tabsStore.settingsSubPage, SettingCategory.diagnostics);
      });

      testWidgets('of the $name is hidden while the flag is off', (tester) async {
        tester.view
          ..physicalSize = Size(width, 900)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        when(remoteConfigStore.diagnosticsEnabled).thenReturn(false);
        await tester.pumpWidget(harness(view));

        expect(find.text(S.current.preferences), findsOneWidget);
        expect(entry, findsNothing);
      });
    }

    testWidgets('has a key for the integration tests', (tester) async {
      when(remoteConfigStore.diagnosticsEnabled).thenReturn(true);
      await tester.pumpWidget(harness(const SettingsMobileView()));

      expect(find.byKey(K.settingsDiagnosticsCategory), findsOneWidget);
    });
  });
}
