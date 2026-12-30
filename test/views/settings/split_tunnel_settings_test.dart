import 'dart:async';
import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:mobx/mobx.dart' hide when;
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/constants/constants.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/ui/keys.dart';
import 'package:mysterium_vpn/generated/l10n.dart';
import 'package:mysterium_vpn/models/models.dart';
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
  InstalledApp(id: 'com.bank', name: 'Bank'),
  InstalledApp(id: 'com.maps', name: 'Maps'),
];

/// A single pixel.
final _icon = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

const _split = AppSplit(mode: SplitTunnelMode.exclude, apps: ['com.bank']);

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

  SplitTunnelStore createStore({SplitTunnelPlatform platform = SplitTunnelPlatform.android}) {
    final store = SplitTunnelStore(
      settings: LocalConnectionSettingsRepository(db: db, prefs: prefs),
      installedApps: installedApps,
      remoteConfigStore: remoteConfig,
      protocolStore: protocolStore,
      authSessionStore: authSessionStore,
      analyticsStore: MockAnalyticsStore(),
      logger: MockTalker(),
      platform: platform,
    );
    addTearDown(store.disposeStore);
    return store;
  }

  /// With the settings and the apps in, which a change made earlier would not survive.
  Future<SplitTunnelStore> loadStore([
    SplitTunnelPlatform platform = SplitTunnelPlatform.android,
  ]) async {
    final store = createStore(platform: platform);
    await asyncWhen((_) => store.loaded);
    await store.loadApps();
    return store;
  }

  void stubApps(List<InstalledApp> apps) =>
      when(installedApps.list(picked: anyNamed('picked'))).thenAnswer((_) async => apps);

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

    stubApps(_apps);
    when(installedApps.programs(any)).thenAnswer(
      (call) async => {
        for (final id in call.positionalArguments.single as Iterable<String>) id: [id],
      },
    );
    when(installedApps.icon(any, size: anyNamed('size'))).thenAnswer((_) async => null);
    when(protocolStore.protocol).thenReturn(ProtocolType.wireguard);
    when(vpnStore.isConnected).thenAnswer((_) => connected.value);
    when(vpnStore.vpnStatus).thenAnswer(
      (_) => connected.value ? VpnConnectionStatus.connected : VpnConnectionStatus.disconnected,
    );
    when(vpnStore.isLoading).thenReturn(false);
    when(authSessionStore.isAuthenticated).thenReturn(true);
    when(dnsStore.hideMalwareContentBlocker).thenReturn(true);
    when(dnsStore.hideNotSafeContentBlocker).thenReturn(true);
    when(refreshIPStore.refreshIPFuture).thenAnswer((_) => ObservableFuture.value(false));

    remoteConfig = MockRemoteConfigStore();
    when(remoteConfig.splitTunnelingEnabled).thenAnswer((_) => flag.value);
    when(remoteConfig.splitTunnelingWindowsEnabled).thenAnswer((_) => flag.value);
    store = await loadStore();
  });

  /// More apps than fit on a screen.
  void stubManyApps() =>
      stubApps([for (var i = 0; i < 40; i++) InstalledApp(id: 'com.app$i', name: 'App $i')]);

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
          scaffoldMessengerKey: snackbarKey,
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

    testWidgets('on a Windows that is too old it says what it takes', (tester) async {
      store = createStore(platform: SplitTunnelPlatform.oldWindows);
      await pump(tester, card);

      expect(find.text(S.current.splitTunnelingOldWindows), findsOneWidget);
      expect(find.byIcon(UntitledUI.chevron_right), findsNothing);
      await tester.tap(find.byKey(K.splitTunnelCard), warnIfMissed: false);
      verifyNever(tabsStore.openSettingsSubPage(any));
    });

    testWidgets('on Windows it is not there for VLESS', (tester) async {
      store = createStore(platform: SplitTunnelPlatform.windows);
      when(protocolStore.protocol).thenReturn(ProtocolType.vless);
      await pump(tester, card);

      expect(find.text(S.current.notAvailableMsg), findsOneWidget);
      expect(find.byIcon(UntitledUI.chevron_right), findsNothing);
    });

    testWidgets('on Windows it tells what the picked apps do', (tester) async {
      store = await loadStore(SplitTunnelPlatform.windows);
      await store.setEnabled(value: true);
      await pump(tester, card);
      expect(find.text(S.current.splitTunnelingModesDesc), findsOneWidget);

      await store.toggleApp('com.bank');
      await tester.pumpAndSettle();
      expect(find.text(S.current.splitTunnelingAppsCount(1)), findsOneWidget);

      await store.setMode(SplitTunnelMode.include);
      await tester.pumpAndSettle();
      expect(find.text(S.current.splitTunnelingModesDesc), findsOneWidget);

      await store.toggleApp('com.bank');
      await store.toggleApp('com.maps');
      await tester.pumpAndSettle();
      expect(find.text(S.current.splitTunnelingIncludeCount(2)), findsOneWidget);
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

      store.onTunnelStart(_split);
      await tester.pumpAndSettle();
      expectCard(shown: false, reason: 'the tunnel is not up');

      runInAction(() => connected.value = true);
      await tester.pumpAndSettle();
      expectCard(shown: true);
      expect(find.text(S.current.splitTunnelingReconnect), findsOneWidget);
      await tester.tap(find.byKey(K.splitTunnelCard));
      verify(tabsStore.openSettingsSubPage(SettingCategory.splitTunneling)).called(1);

      store.onTunnelStart(AppSplit.none);
      await tester.pumpAndSettle();
      expectCard(shown: false, reason: 'everything goes through the VPN');
    });

    testWidgets('without the remote flag another protocol has nothing to undo', (tester) async {
      flag.value = false;
      when(protocolStore.protocol).thenReturn(ProtocolType.openvpn);
      // By the last WireGuard tunnel.
      store.onTunnelStart(_split);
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
      expect(find.byKey(K.splitTunnelModeCard), findsNothing);
      expect(find.byKey(K.splitTunnelAdd), findsNothing);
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

    testWidgets('a screen reader hears the name of an app and whether it is picked', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      when(installedApps.icon(any, size: anyNamed('size'))).thenAnswer((_) async => _icon);
      await store.setEnabled(value: true);
      await store.toggleApp('com.bank');
      await pump(tester, page);
      await tester.tap(find.byType(SearchField));

      for (final (name, picked) in [('Bank', true), ('Maps', false)]) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        expect(
          tester.getSemantics(find.text(name)),
          isSemantics(
            label: name,
            hasCheckedState: true,
            isChecked: picked,
            isFocused: true,
            isImage: false,
          ),
        );
      }
      semantics.dispose();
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
      stubApps(const [InstalledApp(id: 'com.Example.Wallet', name: 'Coins')]);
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
      when(installedApps.list(picked: anyNamed('picked')))
          .thenAnswer((_) => Future.error(StateError('no')));
      await store.setEnabled(value: true);
      await pump(tester, page);
      expect(find.text(S.current.splitTunnelingLoadError), findsOneWidget);

      stubApps(_apps);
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

  group('SplitTunnelSettings on Windows', () {
    const desktop = Size(900, 800);
    const firefox = InstalledApp(
      id: r'C:\Program Files\Mozilla\ff.exe',
      name: 'Firefox',
      programs: [r'C:\Program Files\Mozilla\*'],
    );
    const tool = InstalledApp(
      id: r'D:\tools\tool.exe',
      name: 'The Tool',
      file: 'tool.exe',
      isOnlyPicked: true,
    );

    setUp(() async {
      stubApps(const [firefox, tool]);
      store = await loadStore(SplitTunnelPlatform.windows);
      await store.setEnabled(value: true);
    });

    Finder option(SplitTunnelMode mode) => find.byKey(Key('splitTunnelModeOption_${mode.name}'));

    void expectNotes(List<String> notes) => expect(find.text(notes.join('\n')), findsOneWidget);

    testWidgets('the picked apps can be the only ones that use the VPN', (tester) async {
      await store.toggleApp(tool.id);
      await pump(tester, page, size: desktop);
      expect(find.text(S.current.splitTunnelingExclude), findsOneWidget);
      expectNotes([S.current.splitTunnelingWebViewNote, S.current.splitTunnelingNamesNote]);

      await tester.tap(find.text(S.current.splitTunnelingExclude));
      await tester.pumpAndSettle();
      await tester.tap(find.text(S.current.splitTunnelingInclude).last);
      await tester.pumpAndSettle();
      expect(store.mode, SplitTunnelMode.include);
      expectNotes([
        S.current.splitTunnelingIncludeNone,
        S.current.splitTunnelingWebViewNote,
        S.current.splitTunnelingNamesNote,
      ]);

      await tester.tap(find.text('Firefox'));
      await tester.pumpAndSettle();
      expect(store.selected, {firefox.id});
      expectNotes([
        S.current.splitTunnelingIncludeNote,
        S.current.splitTunnelingWebViewNote,
        S.current.splitTunnelingNamesNote,
      ]);
    });

    testWidgets('the first pick moves nothing', (tester) async {
      for (final mode in SplitTunnelMode.values) {
        await store.setMode(mode);
        // Each note on one line, which takes more room in the font of the tests.
        await pump(tester, page, size: const Size(1600, 800));
        final before = tester.getCenter(find.text('Firefox'));
        await tester.tapAt(before);
        await tester.pumpAndSettle();
        expect(store.selected, {firefox.id});
        expect(tester.getCenter(find.text('Firefox')), before, reason: 'a second click undoes it');
      }
    });

    testWidgets('not everything uses the VPN before a tunnel with a split is gone', (tester) async {
      await store.setMode(SplitTunnelMode.include);
      await store.toggleApp(firefox.id);
      store.onTunnelStart(await store.split(ProtocolType.wireguard));
      connected.value = true;
      await pump(tester, page, size: desktop);

      await tester.tap(find.text('Firefox'));
      await tester.pumpAndSettle();
      expect(find.textContaining(S.current.splitTunnelingIncludeNone), findsNothing);
      expect(find.textContaining('${S.current.splitTunnelingReconnect}\n'), findsOneWidget);

      store.onTunnelStart(AppSplit.none);
      await tester.pumpAndSettle();
      expect(find.textContaining(S.current.splitTunnelingIncludeNone), findsOneWidget);
    });

    testWidgets('there is no kill switch while the VPN tells apps apart', (tester) async {
      Future<void> expectKillSwitch(Matcher matcher) async {
        await tester.pumpAndSettle();
        expect(find.text(S.current.killSwitch), matcher);
      }

      await pump(tester, const ConnectionSettings(), size: desktop);
      for (final mode in SplitTunnelMode.values) {
        await store.setMode(mode);
        await expectKillSwitch(findsOneWidget);
        await store.toggleApp(firefox.id);
        await expectKillSwitch(findsNothing);
      }

      store.onTunnelStart(await store.split(ProtocolType.wireguard));
      runInAction(() => connected.value = true);
      await store.setEnabled(value: false);
      await expectKillSwitch(findsNothing);
      // As while the next config is fetched, with the tunnel still up.
      when(vpnStore.isConnected).thenReturn(false);
      await pump(tester, const ConnectionSettings(), size: desktop);
      await expectKillSwitch(findsNothing);
      runInAction(() => connected.value = false);
      await expectKillSwitch(findsOneWidget);
    });

    testWidgets('a narrow window has a sheet for that', (tester) async {
      await pump(tester, page);
      await tester.tap(find.byKey(K.splitTunnelModeCard));
      await tester.pumpAndSettle();
      expect(find.byKey(K.splitTunnelModeSheet), findsOneWidget);

      await tester.tap(option(SplitTunnelMode.include));
      await tester.pumpAndSettle();
      expect(store.mode, SplitTunnelMode.include);
    });

    testWidgets('a program that was added says that it is one file, and can be removed', (
      tester,
    ) async {
      await store.toggleApp(tool.id);
      await pump(tester, page, size: desktop);
      expect(find.text('The Tool'), findsOneWidget);
      expect(find.text(S.current.splitTunnelingOnlyFile('tool.exe')), findsOneWidget);
      expect(find.byType(Checkbox), findsOneWidget, reason: 'the other row');

      await tester.tap(find.byTooltip(S.current.splitTunnelingRemove));
      await tester.pumpAndSettle();
      expect(store.selected, isEmpty);
      expect(find.text('The Tool'), findsNothing);
      expect(find.text('Firefox'), findsOneWidget);
    });

    testWidgets('a program that was added is there in the mode it was added in', (tester) async {
      await store.toggleApp(tool.id);
      await pump(tester, page, size: desktop);

      await store.setMode(SplitTunnelMode.include);
      await tester.pumpAndSettle();
      expect(find.text('The Tool'), findsNothing);

      await store.setMode(SplitTunnelMode.exclude);
      await tester.pumpAndSettle();
      expect(find.text('The Tool'), findsOneWidget);
    });

    testWidgets('search finds a file but not a folder', (tester) async {
      await pump(tester, page, size: desktop);
      Future<void> search(String text) async {
        await tester.enterText(find.byType(EditableText), text);
        await tester.pumpAndSettle();
      }

      await search('ff.exe');
      expect(find.text('Firefox'), findsOneWidget);
      await search('mozilla');
      expect(find.text(S.current.splitTunnelingNoResults), findsOneWidget);
    });

    testWidgets('the search field stays where it was clicked', (tester) async {
      stubManyApps();
      await pump(tester, page, size: desktop);
      final field = tester.getTopLeft(find.byType(SearchField));

      await tester.enterText(find.byType(EditableText), 'App');
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.byType(SearchField)), field);
    });

    testWidgets('a program can be added', (tester) async {
      await store.toggleApp(tool.id);
      const added = InstalledApp(
        id: r'D:\new.exe',
        name: 'Something new',
        file: 'new.exe',
        isOnlyPicked: true,
      );
      final answer = Completer<InstalledApp?>();
      when(installedApps.pickProgram(picked: anyNamed('picked'))).thenAnswer((_) => answer.future);
      await pump(tester, page, size: desktop);
      await tester.enterText(find.byType(EditableText), 'firefox');
      await tester.pumpAndSettle();
      ButtonSecondary button() => tester.widget(find.byKey(K.splitTunnelAdd));

      await tester.tap(find.byKey(K.splitTunnelAdd));
      await tester.pump();
      expect(button().onPressed, isNull, reason: 'one dialog is enough');

      answer.complete(added);
      await tester.pumpAndSettle();
      expect(button().onPressed, isNotNull);
      expect(store.selected, {tool.id, added.id});
      expect(find.text('Something new'), findsOneWidget, reason: 'the search does not hide it');
      expect(find.text('The Tool'), findsOneWidget);
    });

    testWidgets('a keyboard gets through all apps before the button', (tester) async {
      stubManyApps();
      when(tabsStore.selected).thenReturn(HomeTab.settings);
      when(tabsStore.settingsSubPage).thenReturn(SettingCategory.splitTunneling);
      connected.value = true;
      await pump(tester, const SettingsDesktopRightPanel(), size: desktop);
      await tester.tap(find.byType(SearchField));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);

      for (var i = 0; i < 20; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pumpAndSettle();
      }
      expect(store.selected, {for (var i = 0; i < 20; i++) 'com.app$i'});
      verifyNever(vpnStore.reconnectSession());
    });

    testWidgets('a program can be added once the list is there', (tester) async {
      when(installedApps.list(picked: anyNamed('picked')))
          .thenAnswer((_) => Future.error(StateError('no')));
      await pump(tester, page, size: desktop);
      ButtonSecondary button() => tester.widget(find.byKey(K.splitTunnelAdd));
      expect(button().onPressed, isNull);

      stubApps(const [firefox, tool]);
      await tester.tap(find.text(S.current.retryBtn));
      await tester.pumpAndSettle();
      expect(button().onPressed, isNotNull);
    });

    testWidgets('a program that cannot be added is told, and one not chosen is not', (
      tester,
    ) async {
      await pump(tester, page, size: desktop);
      await tester.enterText(find.byType(EditableText), 'fire');
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(K.splitTunnelAdd));
      await tester.pumpAndSettle();
      expect(find.text(S.current.splitTunnelingAddError), findsNothing);

      when(installedApps.pickProgram(picked: anyNamed('picked')))
          .thenAnswer((_) => Future.error(const UnsuitableProgram()));
      await tester.tap(find.byKey(K.splitTunnelAdd));
      await tester.pumpAndSettle();
      expect(find.text(S.current.splitTunnelingAddError), findsOneWidget);
      expect(find.text('fire'), findsOneWidget, reason: 'the search goes on');
    });

    testWidgets('is locked where Windows is too old', (tester) async {
      store = createStore(platform: SplitTunnelPlatform.oldWindows);
      await pump(tester, page, size: desktop);

      final toggle = tester.widget<Switch>(find.byKey(K.splitTunnelSwitch));
      expect(toggle.onChanged, isNull);
      expect(toggle.value, isFalse);
      expect(find.text(S.current.splitTunnelingOldWindows), findsOneWidget);
      expect(find.byKey(K.splitTunnelModeCard), findsNothing);
      expect(find.text('Firefox'), findsNothing);
    });
  });

  testWidgets('without the remote flag the page only puts the apps back into the VPN', (
    tester,
  ) async {
    await store.toggleApp('com.bank');
    await store.setEnabled(value: true);
    store.onTunnelStart(_split);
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
    store.onTunnelStart(AppSplit.none);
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
      final all = await installedApps.list();
      when(installedApps.list(picked: anyNamed('picked'))).thenAnswer((_) => apps.future);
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

      store.onTunnelStart(_split);
      await tester.pumpAndSettle();
      expect(works(tester), isFalse);
    });

    testWidgets('switching off is something to apply too', (tester) async {
      connected.value = true;
      store.onTunnelStart(_split);
      await pump(tester, const SplitTunnelReconnectBar());
      expect(works(tester), isTrue);

      store.onTunnelStart(AppSplit.none);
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

      // The spinner takes no clicks, but a keyboard still gets there.
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();

      store.onTunnelStart(_split);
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
