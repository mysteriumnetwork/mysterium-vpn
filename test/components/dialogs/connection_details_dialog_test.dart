import 'dart:async';

import 'package:beamer/beamer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/ui/ui.dart';
import 'package:mysterium_vpn/components/dialogs/connection_details_dialog.dart';
import 'package:mysterium_vpn/generated/l10n.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/providers/service_providers.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';

import '../../support/mocks.dart';
import '../../support/test_localizations.dart';

void main() {
  const germany = VPNLocation(
    id: 'DE',
    ipType: IPType.datacenter,
    translations: {'en': 'Germany'},
    countryCode: 'DE',
  );

  late MockVpnStore vpnStore;
  late MockConnectionDisplayStore connectionDisplayStore;
  late MockVpnProtocolStore protocolStore;
  late MockAnalyticsStore analyticsStore;
  late MockSelectedLocationStore selectedLocationStore;
  late MockIpRefreshExhaustionStore ipRefreshExhaustionStore;
  late MockNetworkStatisticsStore statisticsStore;
  late IpRefreshCooldownStore cooldownStore;
  // The cooldown reads this clock; [elapse] moves it together with the timers.
  late DateTime now;
  late Duration uptime;

  setUp(() {
    vpnStore = MockVpnStore();
    connectionDisplayStore = MockConnectionDisplayStore();
    protocolStore = MockVpnProtocolStore();
    analyticsStore = MockAnalyticsStore();
    selectedLocationStore = MockSelectedLocationStore();
    ipRefreshExhaustionStore = MockIpRefreshExhaustionStore();
    statisticsStore = MockNetworkStatisticsStore();
    now = DateTime(2026, 12, 9, 12);
    uptime = Duration.zero;
    cooldownStore = IpRefreshCooldownStore(now: () => now, uptime: () => uptime);

    when(vpnStore.vpnStatus).thenReturn(VpnConnectionStatus.connected);
    when(vpnStore.isConnected).thenReturn(true);
    when(vpnStore.isFetchingConfig).thenReturn(false);
    when(vpnStore.connectedIpPoolCount).thenReturn(4);
    when(vpnStore.connectedAt).thenReturn(DateTime.now());
    when(connectionDisplayStore.connectionIP).thenReturn('203.0.113.5');
    when(connectionDisplayStore.connectedOrDisplayLocation).thenReturn(germany);
    when(protocolStore.protocol).thenReturn(ProtocolType.wireguard);
    when(ipRefreshExhaustionStore.exhaustionNotice).thenReturn(null);
    when(statisticsStore.downloadSpeed).thenReturn(12.5);
    when(statisticsStore.uploadSpeed).thenReturn(3.25);
    when(statisticsStore.totalDownloadInMB).thenReturn(40);
    when(statisticsStore.totalUploadInMB).thenReturn(10);
  });

  Future<void> openDialog(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          vpnStorePOD.overrideWithValue(vpnStore),
          connectionDisplayStorePOD.overrideWithValue(connectionDisplayStore),
          vpnProtocolStorePOD.overrideWithValue(protocolStore),
          analyticsStorePOD.overrideWithValue(analyticsStore),
          selectedLocationStorePOD.overrideWithValue(selectedLocationStore),
          ipRefreshExhaustionStorePOD.overrideWithValue(ipRefreshExhaustionStore),
          ipRefreshCooldownStorePOD.overrideWithValue(cooldownStore),
          networkStatisticsStorePOD.overrideWithValue(statisticsStore),
          loggerPOD.overrideWithValue(MockTalker()),
        ],
        child: BeamerProvider(
          routerDelegate: BeamerDelegate(
            locationBuilder: RoutesLocationBuilder(
              routes: {'/': (_, a, b) => const SizedBox.shrink()},
            ).call,
          ),
          child: MaterialApp(
            theme: DesignSystem.lightTheme,
            locale: testLocale,
            localizationsDelegates: testLocalizationsDelegates,
            supportedLocales: testSupportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => showConnectionDetailsDialog(context),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    // Fixed pumps instead of pumpAndSettle — the dialog runs a periodic timer.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> closeDialog(WidgetTester tester) async {
    Navigator.of(tester.element(find.byType(ModalAppbar))).pop();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('mobile layout is top-aligned directly below the header', (tester) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await openDialog(tester);

    final appbarBottom = tester.getRect(find.byType(ModalAppbar)).bottom;
    final cardTop = tester.getRect(find.byType(LocationStatusCard)).top;
    // Content hugs the header (scroll padding only) — a regression here
    // (e.g. double app-bar inset) pushes it towards the screen centre.
    expect(cardTop - appbarBottom, lessThanOrEqualTo(24));
  });

  testWidgets('shows location, status and all detail rows', (tester) async {
    await openDialog(tester);

    expect(find.text('Germany'), findsOneWidget);
    expect(find.text('Connected'), findsOneWidget);
    expect(find.text('My IP'), findsOneWidget);
    expect(find.text('Hidden'), findsOneWidget);
    expect(find.text('VPN IP'), findsOneWidget);
    expect(find.text('203.0.113.5'), findsOneWidget);
    expect(find.text('IP type'), findsOneWidget);
    expect(find.text('Protocol'), findsOneWidget);
    expect(find.text('WireGuard'), findsOneWidget);
    expect(find.text('IP pool'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('Connected since'), findsOneWidget);
  });

  testWidgets('shows tunnel throughput and totals after the IP pool row', (tester) async {
    await openDialog(tester);

    expect(find.text('Current rate'), findsOneWidget);
    expect(find.text('↓ 12.50 ↑ 3.25 Mbps'), findsOneWidget);
    expect(find.text('Total transferred'), findsOneWidget);
    expect(find.text('↓ 40.0 ↑ 10.0 MB'), findsOneWidget);

    // They belong at the end of the section, after the pool row.
    final poolY = tester.getTopLeft(find.text('IP pool')).dy;
    expect(tester.getTopLeft(find.text('Current rate')).dy, greaterThan(poolY));
    expect(
      tester.getTopLeft(find.text('Total transferred')).dy,
      greaterThan(tester.getTopLeft(find.text('Current rate')).dy),
    );
  });

  testWidgets('refresh triggers an IP refresh via VpnStore', (tester) async {
    await openDialog(tester);

    await tester.tap(find.text('Refresh'));
    await tester.pump();

    verify(analyticsStore.logRefreshIP('203.0.113.5')).called(1);
    verify(selectedLocationStore.value = null).called(1);
    verify(vpnStore.manageConnection(refreshIP: true)).called(1);
  });

  testWidgets('refresh is disabled when the IP pool has a single address', (tester) async {
    when(vpnStore.connectedIpPoolCount).thenReturn(1);
    await openDialog(tester);

    await tester.tap(find.text('Refresh'));
    await tester.pump();

    verifyNever(vpnStore.manageConnection(refreshIP: true));
  });

  testWidgets('refresh is disabled while not fully connected (getting IP)', (tester) async {
    when(vpnStore.isFetchingConfig).thenReturn(true);
    when(vpnStore.isConnected).thenReturn(false);
    await openDialog(tester);

    await tester.tap(find.text('Refresh'));
    await tester.pump();

    verifyNever(vpnStore.manageConnection(refreshIP: true));
  });

  testWidgets('refresh spins and blocks re-press while a refresh is pending', (tester) async {
    final pending = Completer<void>();
    when(vpnStore.manageConnection(refreshIP: true)).thenAnswer((_) => pending.future);
    await openDialog(tester);

    final spin = tester
        .widget<RotationTransition>(
          find.descendant(
            of: find.byType(ButtonTertiary),
            matching: find.byType(RotationTransition),
          ),
        )
        .turns;

    await tester.tap(find.text('Refresh'));
    await tester.pump();
    expect((spin as AnimationController).isAnimating, isTrue);

    await tester.tap(find.text('Refresh'));
    await tester.pump();
    verify(vpnStore.manageConnection(refreshIP: true)).called(1);

    pending.complete();
    await tester.pump();
    expect(spin.isAnimating, isFalse);
  });

  testWidgets('a refresh that fails says something went wrong', (tester) async {
    when(vpnStore.manageConnection(refreshIP: true)).thenAnswer((_) async => throw StateError('x'));
    await openDialog(tester);

    await tester.tap(find.text('Refresh'));
    await tester.pump();

    expect(find.text(S.current.somethingWentWrong), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('a refresh that fails after the dialog closed is still handled', (tester) async {
    final pending = Completer<void>();
    when(vpnStore.manageConnection(refreshIP: true)).thenAnswer((_) => pending.future);
    await openDialog(tester);
    await tester.tap(find.text('Refresh'));
    await tester.pump();

    await closeDialog(tester);
    expect(find.text('Refresh'), findsNothing, reason: 'the dialog must be closed');
    pending.completeError(StateError('x'));
    await tester.pump();

    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('snackbars route to the dialog while it is open', (tester) async {
    await openDialog(tester);

    showSnackbar('refresh failed');
    await tester.pump();

    expect(
      find.descendant(
        of: find.byType(ScaffoldMessenger).last,
        matching: find.text('refresh failed'),
      ),
      findsOneWidget,
    );
    // Let the snackbar's auto-dismiss timer elapse before the test ends.
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('connected-since clamps to zero when connectedAt is in the future', (tester) async {
    when(vpnStore.connectedAt).thenReturn(DateTime.now().add(const Duration(hours: 2)));
    await openDialog(tester);

    expect(find.text('00:00:00'), findsOneWidget);
  });

  testWidgets('shows getting-IP status while fetching config', (tester) async {
    when(vpnStore.isFetchingConfig).thenReturn(true);
    await openDialog(tester);

    expect(find.text('Getting IP address...'), findsOneWidget);
  });

  testWidgets('pool count stays on the requested location while refreshing', (tester) async {
    // Mid-refresh: tunnel down, the connecting location is a specific CITY —
    // its pool must not replace the requested country's count.
    const bucharest = VPNLocation(
      id: 'RO-B',
      ipType: IPType.datacenter,
      translations: {'en': 'Bucharest'},
      countryCode: 'RO',
      nodeCount: 7,
    );
    when(vpnStore.vpnStatus).thenReturn(VpnConnectionStatus.connecting);
    when(vpnStore.isConnected).thenReturn(false);
    when(vpnStore.connectedIpPoolCount).thenReturn(42);
    when(connectionDisplayStore.connectedOrDisplayLocation).thenReturn(bucharest);
    await openDialog(tester);

    expect(find.text('42'), findsOneWidget);
    expect(find.text('7'), findsNothing);
  });

  group('refresh cooldown', () {
    const limitMessage = 'You’ve reached the IP refresh limit. You can request a new IP again in';

    Future<void> elapse(WidgetTester tester, Duration duration) async {
      now = now.add(duration);
      uptime += duration;
      await tester.pump(duration);
    }

    void startCooldown(int seconds, {bool isRefresh = false}) =>
        cooldownStore.onConnectResponse(seconds, askedForNewIp: isRefresh, isRefresh: isRefresh);

    // Its 4s on screen, then the exit animation.
    Future<void> letSnackbarExpire(WidgetTester tester) async {
      await elapse(tester, const Duration(seconds: 5));
      await elapse(tester, const Duration(seconds: 1));
    }

    Future<void> reopenDialog(WidgetTester tester) async {
      await closeDialog(tester);
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    // A small phone, a three-digit pool and the longer label: the widest the row gets.
    testWidgets('the countdown row fits a narrow phone', (tester) async {
      tester.view.physicalSize = const Size(320, 812);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      when(vpnStore.connectedIpPoolCount).thenReturn(128);
      startCooldown(3540);
      await openDialog(tester);

      expect(tester.takeException(), isNull);
      final label = find.text('Refresh in 59:00');
      final card = find.ancestor(of: label, matching: find.byType(DetailCard));
      expect(tester.getRect(label).right, lessThanOrEqualTo(tester.getRect(card).right));
    });

    testWidgets('shows a disabled countdown in place of Refresh', (tester) async {
      startCooldown(137);
      await openDialog(tester);

      expect(find.text('Refresh'), findsNothing);
      await tester.tap(find.text('Refresh in 02:17'));
      await tester.pump();

      verifyNever(vpnStore.manageConnection(refreshIP: true));
    });

    testWidgets('counts down every second', (tester) async {
      startCooldown(137);
      await openDialog(tester);

      await elapse(tester, const Duration(seconds: 1));
      expect(find.text('Refresh in 02:16'), findsOneWidget);

      await elapse(tester, const Duration(seconds: 76));
      expect(find.text('Refresh in 01:00'), findsOneWidget);
    });

    testWidgets('restores Refresh at zero without requesting a new IP', (tester) async {
      startCooldown(3);
      await openDialog(tester);

      await elapse(tester, const Duration(seconds: 3));

      expect(find.text('Refresh'), findsOneWidget);
      verifyNever(vpnStore.manageConnection(refreshIP: true));

      await tester.tap(find.text('Refresh'));
      await tester.pump();
      verify(vpnStore.manageConnection(refreshIP: true)).called(1);
    });

    testWidgets('reopening the dialog does not restart the countdown', (tester) async {
      startCooldown(137);
      await openDialog(tester);
      await elapse(tester, const Duration(seconds: 30));

      await reopenDialog(tester);

      expect(find.text('Refresh in 01:47'), findsOneWidget);
    });

    testWidgets('catches up after time passed without any tick', (tester) async {
      startCooldown(137);
      await openDialog(tester);

      // Backgrounded: the timers were frozen while the clock kept running.
      now = now.add(const Duration(seconds: 100));
      await elapse(tester, const Duration(seconds: 1));

      expect(find.text('Refresh in 00:36'), findsOneWidget);
    });

    // A free-running tick would skip one label and repeat another.
    testWidgets('ticks on whole seconds when opened mid-second', (tester) async {
      startCooldown(137);
      now = now.add(const Duration(milliseconds: 36900));
      await openDialog(tester);
      expect(find.text('Refresh in 01:41'), findsOneWidget);

      await elapse(tester, const Duration(milliseconds: 200));

      expect(find.text('Refresh in 01:40'), findsOneWidget);
    });

    testWidgets('a clock set back after the cooldown ended does not bring it back', (tester) async {
      startCooldown(3);
      await openDialog(tester);
      await elapse(tester, const Duration(seconds: 3));
      await tester.pump();
      expect(find.text('Refresh'), findsOneWidget);

      now = now.subtract(const Duration(hours: 1));
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('Refresh'), findsOneWidget);
      expect(cooldownStore.cooldownUntil, isNull);
    });

    // The limit is known before the reconnect ends; the row changes once, when it does.
    testWidgets('a suppressed refresh keeps its in-flight look until the reconnect ends', (
      tester,
    ) async {
      final pending = Completer<void>();
      when(vpnStore.manageConnection(refreshIP: true)).thenAnswer((_) => pending.future);
      await openDialog(tester);

      await tester.tap(find.text('Refresh'));
      await tester.pump();
      startCooldown(137, isRefresh: true);
      await tester.pump();

      expect(find.text('Refresh'), findsOneWidget);
      expect(find.text('Refresh in 02:17'), findsNothing);

      pending.complete();
      await tester.pump();
      await tester.pump();

      expect(find.text('Refresh in 02:17'), findsOneWidget);

      await letSnackbarExpire(tester);
    });

    testWidgets('a TTL arriving while open starts the countdown', (tester) async {
      await openDialog(tester);
      expect(find.text('Refresh'), findsOneWidget);

      startCooldown(137);
      await tester.pump();

      expect(find.text('Refresh in 02:17'), findsOneWidget);
    });

    testWidgets('an updated TTL replaces the running countdown', (tester) async {
      startCooldown(137);
      await openDialog(tester);
      await elapse(tester, const Duration(seconds: 10));

      startCooldown(600);
      await tester.pump();

      expect(find.text('Refresh in 10:00'), findsOneWidget);
    });

    testWidgets('a suppressed refresh shows the limit snackbar on the dialog', (tester) async {
      await openDialog(tester);

      startCooldown(137, isRefresh: true);
      await tester.pump();

      final messenger = find.byType(ScaffoldMessenger).last;
      expect(
        find.descendant(of: messenger, matching: find.text('$limitMessage 02:17.')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: messenger, matching: find.byIcon(UntitledUI.clock_stopwatch)),
        findsOneWidget,
      );

      // The time in the snackbar runs with the button's.
      await elapse(tester, const Duration(seconds: 1));
      expect(find.text('$limitMessage 02:16.'), findsOneWidget);
      expect(find.text('Refresh in 02:16'), findsOneWidget);

      // The snackbar goes; the countdown stays.
      await letSnackbarExpire(tester);
      expect(find.textContaining(limitMessage), findsNothing);
      expect(find.text('Refresh in 02:10'), findsOneWidget);
    });

    testWidgets('a plain connect at the limit shows no snackbar', (tester) async {
      await openDialog(tester);

      startCooldown(137);
      await tester.pump();

      expect(find.textContaining(limitMessage), findsNothing);
    });
  });

  group('disconnected', () {
    setUp(() {
      when(vpnStore.vpnStatus).thenReturn(VpnConnectionStatus.disconnected);
      when(vpnStore.isConnected).thenReturn(false);
      when(vpnStore.connectedAt).thenReturn(null);
      when(connectionDisplayStore.connectionIP).thenReturn(null);
      when(connectionDisplayStore.isLoading).thenReturn(false);
    });

    testWidgets('shows Connect instead of Refresh and empties the IP rows', (tester) async {
      await openDialog(tester);

      expect(find.text('Disconnected'), findsOneWidget);
      expect(find.text('Connect'), findsOneWidget);
      expect(find.text('Refresh'), findsNothing);
      expect(find.text('Hidden'), findsNothing);
      expect(find.byIcon(UntitledUI.eye_off), findsNothing);
      expect(find.text('...'), findsNothing);
    });

    testWidgets('hides the tunnel counters', (tester) async {
      await openDialog(tester);

      expect(find.text('Current rate'), findsNothing);
      expect(find.text('Total transferred'), findsNothing);
    });

    testWidgets('Connect triggers a connection', (tester) async {
      await openDialog(tester);

      await tester.tap(find.text('Connect'));
      await tester.pump();

      verify(vpnStore.manageConnection()).called(1);
    });

    testWidgets('Connect names where it goes when the location is unavailable', (tester) async {
      const hamburg = VPNLocation(
        id: 'hamburg',
        ipType: IPType.datacenter,
        translations: {'en': 'hamburg'},
        countryCode: 'DE',
      );
      when(connectionDisplayStore.displayLocation).thenReturn(germany);
      when(connectionDisplayStore.isLocationAvailable).thenReturn(false);
      when(connectionDisplayStore.offeredLocation).thenReturn(hamburg);
      when(connectionDisplayStore.targetLocation).thenReturn(hamburg);
      await openDialog(tester);

      expect(find.text('Connect'), findsNothing);
      await tester.tap(find.text('Connect to Hamburg'));
      await tester.pump();

      verify(vpnStore.manageConnection(location: hamburg)).called(1);
    });

    testWidgets('Connect says nearest IP when nothing is offered by name', (tester) async {
      when(connectionDisplayStore.displayLocation).thenReturn(germany);
      when(connectionDisplayStore.isLocationAvailable).thenReturn(false);
      await openDialog(tester);

      expect(find.text('Connect to nearest IP'), findsOneWidget);
    });

    testWidgets('pool count falls back to the rejoin location when nothing is requested', (
      tester,
    ) async {
      const romania = VPNLocation(
        id: 'RO',
        ipType: IPType.datacenter,
        translations: {'en': 'Romania'},
        countryCode: 'RO',
        nodeCount: 9,
      );
      when(vpnStore.connectedIpPoolCount).thenReturn(0);
      when(connectionDisplayStore.connectedOrDisplayLocation).thenReturn(romania);
      await openDialog(tester);

      expect(find.text('9'), findsOneWidget);
    });
  });
}
