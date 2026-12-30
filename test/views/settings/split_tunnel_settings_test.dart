import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:mobx/mobx.dart' hide when;
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/ui/keys.dart';
import 'package:mysterium_vpn/generated/l10n.dart';
import 'package:mysterium_vpn/providers/service_providers.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/repositories/repositories.dart';
import 'package:mysterium_vpn/services/data/storage.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:mysterium_vpn/views/settings/connection_settings.dart';
import 'package:mysterium_vpn/views/settings/settings_desktop_right_panel.dart';
import 'package:mysterium_vpn/views/settings/settings_mobile_view.dart';
import 'package:mysterium_vpn/views/settings/split_tunnel_card.dart';
import 'package:mysterium_vpn/views/settings/split_tunnel_settings.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';

import '../../support/mocks.dart';
import '../../support/split_tunnel_db.dart';
import '../../support/test_localizations.dart';
import '../../support/test_prefs.dart';

const _apps = [
  InstalledApp(packageName: 'com.bank', name: 'Bank'),
  InstalledApp(packageName: 'com.maps', name: 'Maps'),
];

void main() {
  const page = CustomScrollView(slivers: [SplitTunnelSettings()]);

  late SplitTunnelStore store;
  late MockLocalDBService db;
  late SharedPreferenceService prefs;
  late MockInstalledApps installedApps;
  late MockVpnProtocolStore protocolStore;
  late MockVpnStore vpnStore;
  late MockHomeTabsStore tabsStore;
  late MockAuthSessionStore authSessionStore;
  late MockRemoteConfigStore remoteConfig;
  late MockDNSStore dnsStore;
  late MockRefreshIPStore refreshIPStore;
  late MockAnalyticsStore analyticsStore;
  late Observable<bool> connected;
  late Observable<bool> flag;

  SplitTunnelStore createStore() {
    final store = SplitTunnelStore(
      settings: LocalConnectionSettingsRepository(db: db, prefs: prefs),
      installedApps: installedApps,
      remoteConfigStore: remoteConfig,
      protocolStore: protocolStore,
      authSessionStore: authSessionStore,
      analyticsStore: MockAnalyticsStore(),
      logger: MockTalker(),
      isAndroid: true,
    );
    addTearDown(store.disposeStore);
    return store;
  }

  setUp(() async {
    db = splitTunnelDb();
    prefs = await initTestPrefs();
    installedApps = MockInstalledApps();
    protocolStore = MockVpnProtocolStore();
    vpnStore = MockVpnStore();
    tabsStore = MockHomeTabsStore();
    authSessionStore = MockAuthSessionStore();
    dnsStore = MockDNSStore();
    refreshIPStore = MockRefreshIPStore();
    analyticsStore = MockAnalyticsStore();
    connected = Observable(false);
    flag = Observable(true);

    when(installedApps.launchable()).thenAnswer((_) async => _apps);
    when(installedApps.installed(any))
        .thenAnswer((call) async => call.positionalArguments.single as List<String>);
    when(installedApps.icon(any, size: anyNamed('size'))).thenAnswer((_) async => null);
    when(protocolStore.protocol).thenReturn(ProtocolType.wireguard);
    when(vpnStore.isConnected).thenAnswer((_) => connected.value);
    when(vpnStore.isLoading).thenReturn(false);
    when(authSessionStore.isAuthenticated).thenReturn(true);
    when(dnsStore.hideMalwareContentBlocker).thenReturn(true);
    when(dnsStore.hideNotSafeContentBlocker).thenReturn(true);
    when(refreshIPStore.refreshIPFuture).thenAnswer((_) => ObservableFuture.value(false));

    remoteConfig = MockRemoteConfigStore();
    when(remoteConfig.splitTunnelingEnabled).thenAnswer((_) => flag.value);
    store = createStore();
    await pumpEventQueue();
  });

  /// More apps than fit on a screen.
  void stubManyApps() => when(installedApps.launchable()).thenAnswer(
    (_) async => [
      for (var i = 0; i < 40; i++) InstalledApp(packageName: 'com.app$i', name: 'App $i'),
    ],
  );

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    Size size = const Size(390, 1200),
    bool settle = true,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          splitTunnelStorePOD.overrideWithValue(store),
          vpnStorePOD.overrideWithValue(vpnStore),
          vpnProtocolStorePOD.overrideWithValue(protocolStore),
          dnsStorePOD.overrideWithValue(dnsStore),
          refreshIPStorePOD.overrideWithValue(refreshIPStore),
          homeTabsStorePOD.overrideWithValue(tabsStore),
          authSessionStorePOD.overrideWithValue(authSessionStore),
          remoteConfigStorePOD.overrideWithValue(remoteConfig),
          analyticsStorePOD.overrideWithValue(analyticsStore),
          loggerPOD.overrideWithValue(MockTalker()),
        ],
        child: MaterialApp(
          theme: DesignSystem.lightTheme,
          locale: testLocale,
          localizationsDelegates: testLocalizationsDelegates,
          supportedLocales: testSupportedLocales,
          home: Scaffold(body: child),
        ),
      ),
    );
    // A spinner never settles.
    await (settle ? tester.pumpAndSettle() : tester.pump());
  }

  group('SplitTunnelCard', () {
    const card = SplitTunnelCard(position: SettingsCardPosition.single);

    testWidgets('opens the page and tells how many apps skip the VPN', (tester) async {
      await store.toggleApp('com.bank');
      await store.setEnabled(value: true);
      await pump(tester, card);

      expect(find.text(S.current.splitTunnelingAppsCount(1)), findsOneWidget);
      await tester.tap(find.byKey(K.splitTunnelCard));
      verify(tabsStore.openSettingsSubPage(SettingCategory.splitTunneling)).called(1);
    });

    testWidgets('says when the running tunnel is out of date', (tester) async {
      await store.toggleApp('com.bank');
      await store.setEnabled(value: true);
      await pump(tester, card);
      expect(find.text(S.current.splitTunnelingReconnect), findsNothing, reason: 'not connected');

      runInAction(() => connected.value = true);
      await tester.pumpAndSettle();
      expect(find.text(S.current.splitTunnelingReconnect), findsOneWidget);
    });

    testWidgets('opens the page with VLESS too', (tester) async {
      when(protocolStore.protocol).thenReturn(ProtocolType.vless);
      await pump(tester, card);

      expect(find.text(S.current.splitTunnelingNotWithOpenVpn), findsNothing);
      await tester.tap(find.byKey(K.splitTunnelCard));
      verify(tabsStore.openSettingsSubPage(SettingCategory.splitTunneling)).called(1);
    });

    testWidgets('with OpenVPN it says why it does not open', (tester) async {
      when(protocolStore.protocol).thenReturn(ProtocolType.openvpn);
      await pump(tester, card);

      expect(find.text(S.current.splitTunnelingNotWithOpenVpn), findsOneWidget);
      expect(find.byIcon(UntitledUI.chevron_right), findsNothing);
      await tester.tap(find.byKey(K.splitTunnelCard), warnIfMissed: false);
      verifyNever(tabsStore.openSettingsSubPage(any));
    });

    testWidgets('does not open while signed out', (tester) async {
      when(authSessionStore.isAuthenticated).thenReturn(false);
      await pump(tester, card);

      await tester.tap(find.byKey(K.splitTunnelCard), warnIfMissed: false);
      verifyNever(tabsStore.openSettingsSubPage(any));
    });
  });

  group('ConnectionSettings', () {
    const settings = SingleChildScrollView(child: ConnectionSettings());

    void expectCard({required bool shown, String? reason}) => expect(
      find.byKey(K.splitTunnelCard),
      shown ? findsOneWidget : findsNothing,
      reason: reason,
    );

    testWidgets('lead to split tunneling, connected or not', (tester) async {
      await pump(tester, settings);
      expectCard(shown: true);

      runInAction(() => connected.value = true);
      await tester.pumpAndSettle();
      expectCard(shown: true);
    });

    testWidgets('without the remote flag they do while the tunnel leaves apps out', (tester) async {
      flag.value = false;
      await pump(tester, settings);
      expectCard(shown: false);

      store.onTunnelStart(const ['com.bank']);
      await tester.pumpAndSettle();
      expectCard(shown: false, reason: 'the tunnel is not up');

      runInAction(() => connected.value = true);
      await tester.pumpAndSettle();
      expectCard(shown: true);
      expect(find.text(S.current.splitTunnelingReconnect), findsOneWidget);
      await tester.tap(find.byKey(K.splitTunnelCard));
      verify(tabsStore.openSettingsSubPage(SettingCategory.splitTunneling)).called(1);

      store.onTunnelStart(const []);
      await tester.pumpAndSettle();
      expectCard(shown: false, reason: 'everything goes through the VPN');
    });

    testWidgets('without the remote flag another protocol has nothing to undo', (tester) async {
      flag.value = false;
      when(protocolStore.protocol).thenReturn(ProtocolType.openvpn);
      // By the last WireGuard tunnel.
      store.onTunnelStart(const ['com.bank']);
      connected.value = true;
      await pump(tester, settings);
      expectCard(shown: false);
    });
  });

  group('SplitTunnelSettings', () {
    testWidgets('shows the apps once it is switched on', (tester) async {
      await pump(tester, page);
      expect(find.text('Bank'), findsNothing);

      await tester.tap(find.byKey(K.splitTunnelSwitch));
      await tester.pumpAndSettle();
      expect(store.enabled, isTrue);
      expect(find.text('Bank'), findsOneWidget);
      expect(find.text('Maps'), findsOneWidget);
      expect(find.text(S.current.splitTunnelingBlockNote), findsOneWidget);
    });

    testWidgets('tapping an app picks it', (tester) async {
      await store.setEnabled(value: true);
      await pump(tester, page);

      await tester.tap(find.text('Maps'));
      await tester.pumpAndSettle();
      expect(store.selected, {'com.maps'});
      expect(
        tester
            .widget<Checkbox>(
              find.descendant(
                of: find.byKey(const Key('splitTunnelApp_com.maps')),
                matching: find.byType(Checkbox),
              ),
            )
            .value,
        isTrue,
      );
    });

    testWidgets('waits for the settings of the account, or a change would be undone', (
      tester,
    ) async {
      final enabled = Completer<bool>();
      when(db.getSplitTunnelEnabled()).thenAnswer((_) => enabled.future);
      store = createStore();
      await pump(tester, page);
      Switch toggle() => tester.widget(find.byKey(K.splitTunnelSwitch));
      expect(toggle().onChanged, isNull);

      enabled.complete(false);
      await tester.pumpAndSettle();
      expect(toggle().onChanged, isNotNull);
    });

    testWidgets('a hardware keyboard stops once at each app', (tester) async {
      await store.setEnabled(value: true);
      await pump(tester, page);
      await tester.tap(find.byType(SearchField));

      for (final picked in [
        {'com.bank'},
        {'com.bank', 'com.maps'},
      ]) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pumpAndSettle();
        expect(store.selected, picked);
      }
    });

    testWidgets('search narrows the list and says when nothing matches', (tester) async {
      await store.setEnabled(value: true);
      await pump(tester, page);

      await tester.enterText(find.byType(EditableText), 'BAN');
      await tester.pumpAndSettle();
      expect(find.text('Bank'), findsOneWidget);
      expect(find.text('Maps'), findsNothing);

      await tester.enterText(find.byType(EditableText), 'nothing');
      await tester.pumpAndSettle();
      expect(find.text(S.current.splitTunnelingNoResults), findsOneWidget);
    });

    testWidgets('search finds a package name in any case', (tester) async {
      when(installedApps.launchable()).thenAnswer(
        (_) async => const [InstalledApp(packageName: 'com.Example.Wallet', name: 'Coins')],
      );
      await store.setEnabled(value: true);
      await pump(tester, page);

      await tester.enterText(find.byType(EditableText), 'example.w');
      await tester.pumpAndSettle();
      expect(find.text('Coins'), findsOneWidget);
    });

    testWidgets('switching off and on again starts with an empty search', (tester) async {
      await store.setEnabled(value: true);
      await pump(tester, page);
      await tester.enterText(find.byType(EditableText), 'bank');
      await tester.pumpAndSettle();
      expect(find.text('Maps'), findsNothing);

      for (var i = 0; i < 2; i++) {
        await tester.tap(find.byKey(K.splitTunnelSwitch));
        await tester.pumpAndSettle();
      }
      expect(find.text('bank'), findsNothing);
      expect(find.text('Maps'), findsOneWidget);
    });

    testWidgets('a failed list can be retried', (tester) async {
      when(installedApps.launchable()).thenAnswer((_) => Future.error(StateError('no')));
      await store.setEnabled(value: true);
      await pump(tester, page);
      expect(find.text(S.current.splitTunnelingLoadError), findsOneWidget);

      when(installedApps.launchable()).thenAnswer((_) async => _apps);
      await tester.tap(find.text(S.current.retryBtn));
      await tester.pumpAndSettle();
      expect(find.text('Bank'), findsOneWidget);
    });

    testWidgets('is locked with OpenVPN', (tester) async {
      when(protocolStore.protocol).thenReturn(ProtocolType.openvpn);
      await store.setEnabled(value: true);
      await pump(tester, page);

      final toggle = tester.widget<Switch>(find.byKey(K.splitTunnelSwitch));
      expect(toggle.onChanged, isNull);
      expect(find.text(S.current.splitTunnelingNotWithOpenVpn), findsOneWidget);
      expect(find.text('Bank'), findsNothing);
    });
  });

  testWidgets('without the remote flag the page only puts the apps back into the VPN', (
    tester,
  ) async {
    await store.toggleApp('com.bank');
    await store.setEnabled(value: true);
    store.onTunnelStart(const ['com.bank']);
    connected.value = true;
    await pump(tester, const SplitTunnelPage(header: SizedBox(), padding: EdgeInsets.zero));
    Switch toggle() => tester.widget(find.byKey(K.splitTunnelSwitch));
    expect(toggle().value, isTrue);

    runInAction(() => flag.value = false);
    await tester.pumpAndSettle();
    expect(toggle().value, isFalse);
    expect(toggle().onChanged, isNull);
    expect(find.text(S.current.notAvailableMsg), findsOneWidget);
    expect(find.text('Bank'), findsNothing);

    await tester.tap(find.byKey(K.splitTunnelReconnect));
    verify(vpnStore.reconnectSession()).called(1);
    store.onTunnelStart(const []);
    await tester.pumpAndSettle();
    expect(find.byKey(K.splitTunnelReconnect), findsNothing);

    runInAction(() => flag.value = true);
    await tester.pumpAndSettle();
    expect(toggle().value, isTrue);
    expect(store.selected, {'com.bank'});
  });

  group('with a keyboard on a small phone', () {
    // What 360x640 leaves for the page, less the header, the tabs and a keyboard of 270.
    const room = 216.0;

    void openKeyboard(WidgetTester tester) =>
        tester.view.viewInsets = const FakeViewPadding(bottom: 640 - room);

    Future<void> search(WidgetTester tester, String text) async {
      await tester.enterText(find.byType(EditableText), text);
      await tester.pumpAndSettle();
    }

    /// The name and the tick of [app] are between the top of the page and [bottom].
    void expectInView(WidgetTester tester, int app, {double bottom = room}) {
      final row = find.byKey(Key('splitTunnelApp_com.app$app'));
      for (final part in [find.text('App $app'), find.byType(Checkbox)]) {
        final rect = tester.getRect(find.descendant(of: row, matching: part));
        expect(rect.top, greaterThan(0));
        expect(rect.bottom, lessThan(bottom));
      }
    }

    setUp(() async {
      stubManyApps();
      await store.setEnabled(value: true);
    });

    testWidgets('the search makes room for what it finds', (tester) async {
      await pump(tester, page, size: const Size(360, 640));
      await tester.tap(find.byType(SearchField));
      openKeyboard(tester);
      await tester.pumpAndSettle();
      expectInView(tester, 0);

      await search(tester, 'App 39');
      expectInView(tester, 39);
    });

    testWidgets('also when it was tapped before the apps were in', (tester) async {
      final apps = Completer<List<InstalledApp>>();
      final all = await installedApps.launchable();
      when(installedApps.launchable()).thenAnswer((_) => apps.future);
      await pump(tester, page, size: const Size(360, 640), settle: false);
      await tester.tap(find.byType(SearchField));
      openKeyboard(tester);
      await tester.pump();
      apps.complete(all);
      await tester.pumpAndSettle();

      await search(tester, 'App 39');
      expectInView(tester, 39);
    });

    testWidgets('the page does not move while typing', (tester) async {
      await pump(tester, page, size: const Size(360, 640));
      await tester.tap(find.byType(SearchField));
      openKeyboard(tester);
      await tester.pumpAndSettle();
      final field = tester.getTopLeft(find.byType(SearchField));

      for (final text in ['A', 'Ap', 'App']) {
        await tester.enterText(find.byType(EditableText), text);
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 40));
          expect(tester.getTopLeft(find.byType(SearchField)), field);
        }
      }
    });

    testWidgets('a found app stays in view when it is picked while connected', (tester) async {
      connected.value = true;
      await pump(
        tester,
        const SplitTunnelPage(header: SizedBox(), padding: EdgeInsets.zero),
        size: const Size(360, 640),
      );
      await tester.tap(find.byType(SearchField));
      openKeyboard(tester);
      await tester.pumpAndSettle();
      await search(tester, 'App 39');

      await tester.tap(find.byKey(const Key('splitTunnelApp_com.app39')));
      await tester.pumpAndSettle();
      expect(store.selected, {'com.app39'});
      expectInView(tester, 39, bottom: tester.getTopLeft(find.byKey(K.splitTunnelReconnect)).dy);
    });
  });

  group('SplitTunnelReconnectBar', () {
    bool works(WidgetTester tester) =>
        tester.widget<ButtonPrimary>(find.byKey(K.splitTunnelReconnect)).onPressed != null;

    testWidgets('is there while connected, and works once there is something to apply', (
      tester,
    ) async {
      await store.setEnabled(value: true);
      await pump(tester, const SplitTunnelReconnectBar());
      expect(find.byKey(K.splitTunnelReconnect), findsNothing, reason: 'not connected');

      runInAction(() => connected.value = true);
      await tester.pumpAndSettle();
      expect(works(tester), isFalse);

      await store.toggleApp('com.bank');
      await tester.pumpAndSettle();
      expect(works(tester), isTrue);

      store.onTunnelStart(const ['com.bank']);
      await tester.pumpAndSettle();
      expect(works(tester), isFalse);
    });

    testWidgets('switching off is something to apply too', (tester) async {
      connected.value = true;
      store.onTunnelStart(const ['com.bank']);
      await pump(tester, const SplitTunnelReconnectBar());
      expect(works(tester), isTrue);

      store.onTunnelStart(const []);
      await tester.pumpAndSettle();
      expect(find.byKey(K.splitTunnelReconnect), findsNothing);
    });

    testWidgets('waits for a connect that runs already', (tester) async {
      when(vpnStore.isLoading).thenReturn(true);
      connected.value = true;
      await store.setEnabled(value: true);
      await store.toggleApp('com.bank');
      await pump(tester, const SplitTunnelReconnectBar());
      expect(works(tester), isFalse);
    });

    testWidgets('works with VLESS too', (tester) async {
      when(protocolStore.protocol).thenReturn(ProtocolType.vless);
      connected.value = true;
      await store.setEnabled(value: true);
      await store.toggleApp('com.bank');
      await pump(tester, const SplitTunnelReconnectBar());
      expect(works(tester), isTrue);
    });

    testWidgets('does not show with OpenVPN', (tester) async {
      when(protocolStore.protocol).thenReturn(ProtocolType.openvpn);
      connected.value = true;
      await store.setEnabled(value: true);
      await store.toggleApp('com.bank');
      await pump(tester, const SplitTunnelReconnectBar());
      expect(find.byKey(K.splitTunnelReconnect), findsNothing);
    });

    testWidgets('stays with a spinner until the reconnect is done', (tester) async {
      final reconnect = Completer<void>();
      when(vpnStore.reconnectSession()).thenAnswer((_) => reconnect.future);
      connected.value = true;
      await store.setEnabled(value: true);
      await store.toggleApp('com.bank');
      await pump(tester, const SplitTunnelReconnectBar());

      await tester.tap(find.byKey(K.splitTunnelReconnect));
      runInAction(() => connected.value = false);
      await tester.pump();
      await tester.pump();
      expect(
        find.descendant(
          of: find.byKey(K.splitTunnelReconnect),
          matching: find.byType(CupertinoActivityIndicator),
        ),
        findsWidgets,
      );

      store.onTunnelStart(const ['com.bank']);
      runInAction(() => connected.value = true);
      reconnect.complete();
      await tester.pumpAndSettle();
      expect(works(tester), isFalse);
      verify(vpnStore.reconnectSession()).called(1);
      verify(analyticsStore.logEvent(AnalyticsEvent.splitTunnelReconnectClicked)).called(1);
    });
  });

  for (final (name, view, size) in const [
    ('phone', SettingsMobileView(), Size(390, 800)),
    ('tablet', SettingsDesktopRightPanel(), Size(900, 800)),
  ]) {
    testWidgets('$name: picking an app while connected moves nothing', (tester) async {
      stubManyApps();
      when(tabsStore.selected).thenReturn(HomeTab.settings);
      when(tabsStore.settingsSubPage).thenReturn(SettingCategory.splitTunneling);
      connected.value = true;
      await store.setEnabled(value: true);
      await pump(tester, view, size: size);

      // The lowest app in view, where a button that appears would push it out.
      final button = tester.getTopLeft(find.byKey(K.splitTunnelReconnect));
      final spot = Offset(size.width / 2, button.dy - 40);
      await tester.tapAt(spot);
      await tester.pumpAndSettle();
      expect(store.selected, hasLength(1));
      expect(tester.getTopLeft(find.byKey(K.splitTunnelReconnect)), button);

      await tester.tapAt(spot);
      await tester.pumpAndSettle();
      expect(store.selected, isEmpty, reason: 'a second tap takes the pick back');
      verifyNever(vpnStore.reconnectSession());

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -5000));
      await tester.pumpAndSettle();
      expect(find.text('App 39').hitTestable(), findsOneWidget);
      expect(find.byKey(K.splitTunnelReconnect).hitTestable(), findsOneWidget);
    });
  }

  group('on a tablet', () {
    setUp(() {
      when(tabsStore.selected).thenReturn(HomeTab.settings);
      when(tabsStore.settingsSubPage).thenReturn(SettingCategory.splitTunneling);
    });

    testWidgets('the arrow leads back to the connection settings', (tester) async {
      await pump(tester, const SettingsDesktopRightPanel(), size: const Size(900, 800));

      await tester.tap(find.byTooltip(S.current.connectionSettingLbl));
      verify(tabsStore.closeSettingsSubPage()).called(1);
    });

    testWidgets('so does the system back button', (tester) async {
      await pump(tester, const SettingsDesktopRightPanel(), size: const Size(900, 800));

      await tester.binding.handlePopRoute();
      verify(tabsStore.closeSettingsSubPage()).called(1);
    });

    testWidgets('which is left alone behind another tab', (tester) async {
      when(tabsStore.selected).thenReturn(HomeTab.map);
      await pump(tester, const SettingsDesktopRightPanel(), size: const Size(900, 800));

      await tester.binding.handlePopRoute();
      verifyNever(tabsStore.closeSettingsSubPage());
    });
  });
}
