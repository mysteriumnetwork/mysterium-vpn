import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart' as dio;
import 'package:flutter_test/flutter_test.dart';
import 'package:mobx/mobx.dart' hide when;
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
import 'package:mysterium_vpn/env.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/services/services.dart';
import 'package:mysterium_vpn/stores/stores.dart';

import '../support/mocks.dart';

const _exitIp = '203.0.113.7';
const _newExitIp = '203.0.113.99';
const _homeIp = '198.51.100.4';
final _now = DateTime.utc(2026, 12, 30, 10);

const _location = VPNLocation(
  id: 'de',
  ipType: IPType.datacenter,
  translations: {'en': 'Germany'},
  countryCode: 'DE',
);

void main() {
  late MockDiagnosticsProbe probe;
  late MockTunnelHealthProbe tunnelProbe;
  late MockMQTTService mqtt;
  late MockVpnStore vpnStore;
  late MockVpnProtocolStore protocolStore;
  late MockDNSStore dnsStore;
  late MockAuthSessionStore authSessionStore;
  late MockSubscriptionStore subscriptionStore;
  late MockPushNotificationsStore pushNotificationsStore;
  late MockUpdateAvailableStore updateAvailableStore;
  late MockRemoteConfigStore remoteConfigStore;
  late MockRealIPInfoStore realIPInfoStore;
  late MockAnalyticsStore analyticsStore;
  late List<ConnectivityResult> networks;
  late DiagnosticsStore store;

  ApiException apiException({required bool answered}) => ApiException(
    dio.RequestOptions(path: 'https://$_homeIp/healthcheck'),
    'failed at $_homeIp',
    code: answered ? 503 : 0,
    kind: answered ? ApiErrorKind.unavailable : ApiErrorKind.unreachable,
    identifier: 'identifier',
    endpoint: '/healthcheck',
    severity: ExceptionSeverity.low,
    response: answered ? dio.Response(requestOptions: dio.RequestOptions(), statusCode: 503) : null,
  );

  void networkIsDown() {
    const error = SocketException(
      'Failed host lookup',
      osError: OSError('Network is unreachable', 51),
    );
    when(probe.internet()).thenAnswer((_) async => throw error);
    when(probe.dns()).thenAnswer((_) async => throw error);
    when(probe.udp()).thenAnswer((_) async => throw const NoUdpReplyException());
    when(probe.api()).thenAnswer((_) async => throw apiException(answered: false));
  }

  void connectedWith({
    TunnelHealthLeg tunnelled = const (
      elapsed: Duration(milliseconds: 80),
      ip: _exitIp,
      error: null,
    ),
    TunnelHealthLeg direct = const (elapsed: Duration(milliseconds: 40), ip: _homeIp, error: null),
    bool controlReachable = false,
    String exitIp = _exitIp,
  }) {
    when(vpnStore.isConnected).thenReturn(true);
    when(vpnStore.vpnStatus).thenReturn(VpnConnectionStatus.connected);
    when(vpnStore.location).thenReturn(_location);
    when(vpnStore.vpnConnection)
        .thenReturn(VpnConnection(connectionIP: exitIp, location: _location, sessionId: 'a1b2'));
    when(tunnelProbe.probe(exitIp: exitIp, controlIps: anyNamed('controlIps'))).thenAnswer(
      (_) async => TunnelHealthSample(
        tunnelled: tunnelled,
        direct: direct,
        bypassVerified: true,
        controlReachable: controlReachable,
      ),
    );
  }

  const deadLeg = (elapsed: null, ip: null, error: 'connectionTimeout');

  DiagnosticsStore createStore({bool hasVpnPermission = true}) => DiagnosticsStore(
    probe: probe,
    tunnelProbe: tunnelProbe,
    mqtt: mqtt,
    vpnStore: vpnStore,
    protocolStore: protocolStore,
    dnsStore: dnsStore,
    authSessionStore: authSessionStore,
    subscriptionStore: subscriptionStore,
    pushNotificationsStore: pushNotificationsStore,
    updateAvailableStore: updateAvailableStore,
    remoteConfigStore: remoteConfigStore,
    realIPInfoStore: realIPInfoStore,
    analyticsStore: analyticsStore,
    logger: MockTalker(),
    buildInfo: BuildInfo(buildNumber: 42, buildVersion: '3.0.0'),
    device: 'Pixel 9, Android 16',
    hasVpnPermission: hasVpnPermission,
    connectivity: () async => networks,
    clock: () => _now,
  );

  DiagnosticFinding? found(DiagnosticCheck check) => store.resultOf(check)?.finding;

  setUp(() {
    probe = MockDiagnosticsProbe();
    tunnelProbe = MockTunnelHealthProbe();
    mqtt = MockMQTTService();
    vpnStore = MockVpnStore();
    protocolStore = MockVpnProtocolStore();
    dnsStore = MockDNSStore();
    authSessionStore = MockAuthSessionStore();
    subscriptionStore = MockSubscriptionStore();
    pushNotificationsStore = MockPushNotificationsStore();
    updateAvailableStore = MockUpdateAvailableStore();
    remoteConfigStore = MockRemoteConfigStore();
    realIPInfoStore = MockRealIPInfoStore();
    analyticsStore = MockAnalyticsStore();
    networks = [ConnectivityResult.wifi];

    when(probe.internet()).thenAnswer((_) async => const Duration(milliseconds: 11));
    when(probe.dns()).thenAnswer((_) async => const Duration(milliseconds: 12));
    when(probe.udp()).thenAnswer((_) async => const Duration(milliseconds: 13));
    when(probe.api()).thenAnswer(
      (_) async => (
        latency: const Duration(milliseconds: 14),
        serverTime: _now.subtract(const Duration(seconds: 2)),
        version: '0.570',
      ),
    );
    when(mqtt.isStarted()).thenReturn(true);
    when(vpnStore.isConnected).thenReturn(false);
    when(vpnStore.vpnStatus).thenReturn(VpnConnectionStatus.disconnected);
    when(vpnStore.isTunnelConfigured()).thenAnswer((_) async => true);
    when(protocolStore.protocol).thenReturn(ProtocolType.wireguard);
    when(dnsStore.appliedBlocker).thenReturn(BlockerType.none);
    when(authSessionStore.isAuthenticated).thenReturn(true);
    when(subscriptionStore.subscriptionFuture)
        .thenAnswer((_) => ObservableFuture.value(Subscription(active: true)));
    when(pushNotificationsStore.supportsPushNotifications).thenReturn(true);
    when(pushNotificationsStore.pushNotificationsPermissionGranted).thenReturn(true);
    when(updateAvailableStore.appUpdateAvailable).thenReturn(false);
    when(updateAvailableStore.isLatestVersionKnown).thenReturn(true);
    when(remoteConfigStore.mqttExperiment).thenReturn(true);
    when(remoteConfigStore.tunnelHealthConfig).thenReturn(const TunnelHealthConfig());
    when(realIPInfoStore.info)
        .thenReturn(const IPInfo(ip: _homeIp, country: 'LT', city: 'Vilnius'));

    store = createStore();
  });

  test('passes when everything works, with the VPN off as neither good nor bad', () async {
    await store.run();

    expect(store.status, DiagnosticStatus.passed);
    expect(
      {for (final check in store.checks) check: found(check)},
      {
        DiagnosticCheck.internet: DiagnosticFinding.internetUp,
        DiagnosticCheck.dns: DiagnosticFinding.dnsUp,
        DiagnosticCheck.udp: DiagnosticFinding.udpUp,
        DiagnosticCheck.api: DiagnosticFinding.apiUp,
        DiagnosticCheck.liveUpdates: DiagnosticFinding.liveUpdatesUp,
        DiagnosticCheck.tunnel: DiagnosticFinding.tunnelOff,
        DiagnosticCheck.vpnPermission: DiagnosticFinding.vpnPermissionGranted,
        DiagnosticCheck.account: DiagnosticFinding.signedIn,
        DiagnosticCheck.subscription: DiagnosticFinding.subscriptionActive,
        DiagnosticCheck.appVersion: DiagnosticFinding.appVersionLatest,
        DiagnosticCheck.notifications: DiagnosticFinding.notificationsOn,
        DiagnosticCheck.clock: DiagnosticFinding.clockRight,
      },
    );
    expect(store.resultOf(DiagnosticCheck.udp)?.latency, const Duration(milliseconds: 13));
    verifyNever(tunnelProbe.probe(exitIp: anyNamed('exitIp'), controlIps: anyNamed('controlIps')));
  });

  group('while running', () {
    test('shows each result as it arrives', () async {
      final udp = Completer<Duration>();
      when(probe.udp()).thenAnswer((_) => udp.future);

      final run = store.run();
      expect(store.isRunning, isTrue);
      expect(store.checks, contains(DiagnosticCheck.internet));
      await pumpEventQueue();

      expect(found(DiagnosticCheck.internet), DiagnosticFinding.internetUp);
      expect(store.checks, contains(DiagnosticCheck.udp));
      expect(store.resultOf(DiagnosticCheck.udp), isNull);

      udp.complete(Duration.zero);
      await run;
      expect(store.isRunning, isFalse);
      expect(found(DiagnosticCheck.udp), DiagnosticFinding.udpUp);
    });

    test('does not start a second run', () async {
      await Future.wait([store.run(), store.run()]);

      verify(probe.internet()).called(1);
    });

    test('a later run replaces the results', () async {
      when(probe.dns()).thenAnswer((_) async => throw const SocketException('nope'));
      await store.run();
      expect(found(DiagnosticCheck.dns), DiagnosticFinding.dnsDown);

      when(probe.dns()).thenAnswer((_) async => Duration.zero);
      await store.run();
      expect(found(DiagnosticCheck.dns), DiagnosticFinding.dnsUp);
      expect(store.status, DiagnosticStatus.passed);
    });
  });

  group('network', () {
    test('without internet blames only the internet', () async {
      networkIsDown();
      when(mqtt.isStarted()).thenReturn(false);

      await store.run();

      expect(store.status, DiagnosticStatus.failed);
      expect(found(DiagnosticCheck.internet), DiagnosticFinding.internetDown);
      for (final check in [
        DiagnosticCheck.dns,
        DiagnosticCheck.udp,
        DiagnosticCheck.api,
        DiagnosticCheck.liveUpdates,
        DiagnosticCheck.clock,
      ]) {
        expect(found(check), DiagnosticFinding.notChecked, reason: check.name);
      }
    });

    test(
      'an API that answers means there is internet, even with the known hosts blocked',
      () async {
        when(probe.internet()).thenAnswer((_) async => throw const SocketException('blocked'));

        await store.run();

        expect(found(DiagnosticCheck.internet), DiagnosticFinding.internetUp);
        expect(store.resultOf(DiagnosticCheck.internet)?.latency, isNull);
      },
    );

    test('UDP that gets through means there is internet', () async {
      networkIsDown();
      when(probe.udp()).thenAnswer((_) async => Duration.zero);

      await store.run();

      expect(found(DiagnosticCheck.internet), DiagnosticFinding.internetUp);
      expect(found(DiagnosticCheck.udp), DiagnosticFinding.udpUp);
    });

    test('live updates that have not noticed a dead network do not count', () async {
      networkIsDown();
      when(mqtt.isStarted()).thenReturn(true);

      await store.run();

      expect(found(DiagnosticCheck.liveUpdates), DiagnosticFinding.notChecked);
    });

    test('a cached lookup does not show that DNS works', () async {
      networkIsDown();
      when(probe.dns()).thenAnswer((_) async => Duration.zero);

      await store.run();

      expect(found(DiagnosticCheck.dns), DiagnosticFinding.notChecked);
    });

    test('a failed lookup is the fault of DNS when there is internet', () async {
      when(probe.dns()).thenAnswer((_) async => throw const SocketException('nope'));

      await store.run();

      expect(found(DiagnosticCheck.dns), DiagnosticFinding.dnsDown);
    });

    for (final (protocol, finding) in [
      (ProtocolType.wireguard, DiagnosticFinding.udpBlocked),
      (ProtocolType.openvpn, DiagnosticFinding.udpBlockedUnused),
    ]) {
      test('blocked UDP is ${finding.status.name} on ${protocol.name}', () async {
        when(probe.udp()).thenAnswer((_) async => throw const NoUdpReplyException());
        when(protocolStore.protocol).thenReturn(protocol);

        await store.run();

        expect(found(DiagnosticCheck.udp), finding);
        expect(store.status, finding.status);
      });
    }

    for (final protocol in ProtocolType.values) {
      test('a missing UDP reply through a ${protocol.name} tunnel blames no network', () async {
        connectedWith();
        when(probe.udp()).thenAnswer((_) async => throw const NoUdpReplyException());
        when(protocolStore.protocol).thenReturn(protocol);

        await store.run();

        expect(found(DiagnosticCheck.tunnel), DiagnosticFinding.tunnelUp);
        expect(found(DiagnosticCheck.udp), DiagnosticFinding.notChecked);
        expect(store.status, DiagnosticStatus.passed);
      });
    }

    for (final (name, error) in [
      ('has no server address', const SocketException('no address')),
      ('timed out looking it up', TimeoutException('lookup')),
    ]) {
      test('UDP is not blamed when the check $name', () async {
        when(probe.udp()).thenAnswer((_) async => throw error);

        await store.run();

        expect(found(DiagnosticCheck.udp), DiagnosticFinding.notChecked);
      });
    }

    for (final (answered, finding) in [
      (true, DiagnosticFinding.apiError),
      (false, DiagnosticFinding.apiUnreachable),
    ]) {
      test(
        'an API failure ${answered ? 'with' : 'without'} an answer is ${finding.name}',
        () async {
          when(probe.api()).thenAnswer((_) async => throw apiException(answered: answered));

          await store.run();

          expect(found(DiagnosticCheck.api), finding);
          expect(found(DiagnosticCheck.clock), DiagnosticFinding.notChecked);
        },
      );
    }

    test('live updates that are down are a warning', () async {
      when(mqtt.isStarted()).thenReturn(false);

      await store.run();

      expect(found(DiagnosticCheck.liveUpdates), DiagnosticFinding.liveUpdatesDown);
      expect(store.status, DiagnosticStatus.warning);
    });

    test('live updates are left out when they are off for the user', () async {
      when(remoteConfigStore.mqttExperiment).thenReturn(false);

      await store.run();

      expect(store.checks, isNot(contains(DiagnosticCheck.liveUpdates)));
    });
  });

  group('tunnel', () {
    test('is up when traffic leaves from the exit', () async {
      connectedWith();

      await store.run();

      expect(found(DiagnosticCheck.tunnel), DiagnosticFinding.tunnelUp);
      expect(store.resultOf(DiagnosticCheck.tunnel)?.latency, const Duration(milliseconds: 80));
      expect(store.status, DiagnosticStatus.passed);
    });

    for (final (name, direct, controlReachable) in [
      (
        'a request around it works',
        (elapsed: const Duration(milliseconds: 40), ip: _homeIp, error: null),
        false,
      ),
      ('only a control address is reachable', deadLeg, true),
    ]) {
      test('a dead one is blamed instead of the network when $name', () async {
        connectedWith(tunnelled: deadLeg, direct: direct, controlReachable: controlReachable);
        networkIsDown();

        await store.run();

        expect(found(DiagnosticCheck.tunnel), DiagnosticFinding.tunnelNoTraffic);
        expect(found(DiagnosticCheck.internet), DiagnosticFinding.internetUp);
        expect(found(DiagnosticCheck.udp), DiagnosticFinding.notChecked);
        expect(found(DiagnosticCheck.api), DiagnosticFinding.notChecked);
      });
    }

    test('is not blamed when the network is dead too', () async {
      connectedWith(tunnelled: deadLeg, direct: deadLeg);
      networkIsDown();

      await store.run();

      expect(found(DiagnosticCheck.tunnel), DiagnosticFinding.notChecked);
      expect(found(DiagnosticCheck.internet), DiagnosticFinding.internetDown);
    });

    test('is not called up when its own request failed, even with internet', () async {
      connectedWith(tunnelled: deadLeg);

      await store.run();

      expect(found(DiagnosticCheck.internet), DiagnosticFinding.internetUp);
      expect(found(DiagnosticCheck.tunnel), DiagnosticFinding.notChecked);
      expect(store.report(), contains('tunnel: info (notChecked), connectionTimeout'));
    });

    for (final (name, tunnelled, direct, exitIp) in [
      ('the reply names no address', null, _homeIp, _exitIp),
      ('the reply is no address', 'Service unavailable', _homeIp, _exitIp),
      ('the direct reply is no address', _newExitIp, 'Service unavailable', _exitIp),
      ('both replies are the same error', 'Bad gateway', 'Bad gateway', _exitIp),
      ('there is no other address to compare with', _newExitIp, null, _exitIp),
      ('both requests take the same way and the exit is unknown', _newExitIp, _newExitIp, ''),
      ('the addresses are of different kinds', '2001:db8::7', _homeIp, _exitIp),
    ]) {
      test('is not judged when $name', () async {
        connectedWith(
          tunnelled: (elapsed: Duration.zero, ip: tunnelled, error: null),
          direct: (elapsed: Duration.zero, ip: direct, error: null),
          exitIp: exitIp,
        );

        await store.run();

        expect(found(DiagnosticCheck.tunnel), DiagnosticFinding.notChecked);
      });
    }

    test('is up when the same IPv6 address is written differently', () async {
      connectedWith(
        tunnelled: (elapsed: Duration.zero, ip: '2001:db8::7', error: null),
        exitIp: '2001:DB8:0:0:0:0:0:7',
      );

      await store.run();

      expect(found(DiagnosticCheck.tunnel), DiagnosticFinding.tunnelUp);
    });

    for (final protocol in ProtocolType.values) {
      test('is not called dead over ${protocol.name} when UDP gets through', () async {
        when(protocolStore.protocol).thenReturn(protocol);
        connectedWith(
          tunnelled: deadLeg,
          direct: protocol == ProtocolType.vless
              ? deadLeg
              : (elapsed: Duration.zero, ip: _homeIp, error: null),
          controlReachable: true,
        );
        networkIsDown();
        when(probe.udp()).thenAnswer((_) async => Duration.zero);

        await store.run();

        expect(found(DiagnosticCheck.udp), DiagnosticFinding.udpUp);
        expect(found(DiagnosticCheck.internet), DiagnosticFinding.internetUp);
        expect(found(DiagnosticCheck.tunnel), DiagnosticFinding.notChecked);
        expect(found(DiagnosticCheck.api), DiagnosticFinding.apiUnreachable);
      });
    }

    test('is bypassed even when the exit was looked up around it', () async {
      connectedWith(tunnelled: (elapsed: Duration.zero, ip: _homeIp, error: null), exitIp: _homeIp);

      await store.run();

      expect(found(DiagnosticCheck.tunnel), DiagnosticFinding.tunnelBypassed);
    });

    test('is up when the direct request takes the tunnel too', () async {
      connectedWith(direct: (elapsed: Duration.zero, ip: _exitIp, error: null));

      await store.run();

      expect(found(DiagnosticCheck.tunnel), DiagnosticFinding.tunnelUp);
    });

    group('over VLESS, which takes every request,', () {
      setUp(() => when(protocolStore.protocol).thenReturn(ProtocolType.vless));

      test('is up when traffic leaves from the exit', () async {
        connectedWith(direct: (elapsed: Duration.zero, ip: _exitIp, error: null));

        await store.run();

        expect(found(DiagnosticCheck.tunnel), DiagnosticFinding.tunnelUp);
      });

      test('is not judged by an address that is neither the exit nor the own one', () async {
        connectedWith(
          tunnelled: (elapsed: Duration.zero, ip: _newExitIp, error: null),
          direct: (elapsed: Duration.zero, ip: _newExitIp, error: null),
        );

        await store.run();

        expect(found(DiagnosticCheck.tunnel), DiagnosticFinding.notChecked);
      });

      test(
        'a dead one leaves the network unknown, as the control address proves nothing',
        () async {
          connectedWith(tunnelled: deadLeg, direct: deadLeg, controlReachable: true);
          networkIsDown();

          await store.run();

          expect(found(DiagnosticCheck.tunnel), DiagnosticFinding.tunnelNoTraffic);
          expect(found(DiagnosticCheck.internet), DiagnosticFinding.notChecked);
          expect(found(DiagnosticCheck.udp), DiagnosticFinding.notChecked);
          expect(found(DiagnosticCheck.api), DiagnosticFinding.notChecked);
        },
      );

      test('a direct request that works shows that traffic gets through', () async {
        connectedWith(tunnelled: deadLeg);
        networkIsDown();

        await store.run();

        expect(found(DiagnosticCheck.tunnel), DiagnosticFinding.notChecked);
        expect(found(DiagnosticCheck.internet), DiagnosticFinding.internetUp);
      });
    });

    test('is bypassed when traffic leaves from the own address', () async {
      connectedWith(tunnelled: (elapsed: Duration.zero, ip: _homeIp, error: null));

      await store.run();

      expect(found(DiagnosticCheck.tunnel), DiagnosticFinding.tunnelBypassed);
    });

    test('is not bypassed when only the exit changed its address', () async {
      connectedWith(tunnelled: (elapsed: Duration.zero, ip: _newExitIp, error: null));

      await store.run();

      expect(found(DiagnosticCheck.tunnel), DiagnosticFinding.tunnelUp);
    });
  });

  group('other VPN', () {
    test('is reported while ours is off', () async {
      networks = [ConnectivityResult.wifi, ConnectivityResult.vpn];

      await store.run();

      expect(found(DiagnosticCheck.otherVpn), DiagnosticFinding.otherVpnOn);
    });

    test('is not mistaken for ours', () async {
      connectedWith();
      networks = [ConnectivityResult.wifi, ConnectivityResult.vpn];

      await store.run();

      expect(store.checks, isNot(contains(DiagnosticCheck.otherVpn)));
    });
  });

  group('app', () {
    test('a missing VPN permission is a warning', () async {
      when(vpnStore.isTunnelConfigured()).thenAnswer((_) async => false);

      await store.run();

      expect(found(DiagnosticCheck.vpnPermission), DiagnosticFinding.vpnPermissionMissing);
    });

    test('the VPN permission is left out where the system has none', () async {
      when(vpnStore.isTunnelConfigured()).thenAnswer((_) async => false);
      store = createStore(hasVpnPermission: false);

      await store.run();

      expect(store.checks, isNot(contains(DiagnosticCheck.vpnPermission)));
      expect(store.status, DiagnosticStatus.passed);
    });

    test('a check that throws is not checked and does not stop the rest', () async {
      when(vpnStore.isTunnelConfigured()).thenAnswer((_) async => throw Exception('no plugin'));

      await store.run();

      expect(found(DiagnosticCheck.vpnPermission), DiagnosticFinding.notChecked);
      expect(store.isRunning, isFalse);
      expect(store.status, DiagnosticStatus.passed);
    });

    test('has no subscription to check when signed out', () async {
      when(authSessionStore.isAuthenticated).thenReturn(false);

      await store.run();

      expect(found(DiagnosticCheck.account), DiagnosticFinding.signedOut);
      expect(store.checks, isNot(contains(DiagnosticCheck.subscription)));
    });

    for (final (subscription, finding) in [
      (Subscription(active: true, paused: true), DiagnosticFinding.subscriptionPaused),
      (Subscription(active: false), DiagnosticFinding.subscriptionMissing),
    ]) {
      test('the subscription is ${finding.name}', () async {
        when(subscriptionStore.subscriptionFuture)
            .thenAnswer((_) => ObservableFuture.value(subscription));

        await store.run();

        expect(found(DiagnosticCheck.subscription), finding);
      });
    }

    test('an older app is a warning', () async {
      when(updateAvailableStore.appUpdateAvailable).thenReturn(true);

      await store.run();

      expect(found(DiagnosticCheck.appVersion), DiagnosticFinding.appVersionOutdated);
    });

    test('is not called current when the latest version is unknown', () async {
      when(updateAvailableStore.isLatestVersionKnown).thenReturn(false);

      await store.run();

      expect(found(DiagnosticCheck.appVersion), DiagnosticFinding.notChecked);
    });

    test('notifications are left out where there are none', () async {
      when(pushNotificationsStore.supportsPushNotifications).thenReturn(false);

      await store.run();

      expect(store.checks, isNot(contains(DiagnosticCheck.notifications)));
    });

    for (final (skew, finding) in [
      (const Duration(minutes: 4), DiagnosticFinding.clockRight),
      (const Duration(minutes: 6), DiagnosticFinding.clockWrong),
      (const Duration(minutes: -6), DiagnosticFinding.clockWrong),
    ]) {
      test('a clock ${skew.inMinutes} minutes ahead is ${finding.name}', () async {
        when(probe.api()).thenAnswer(
          (_) async => (latency: Duration.zero, serverTime: _now.subtract(skew), version: null),
        );

        await store.run();

        expect(found(DiagnosticCheck.clock), finding);
      });
    }
  });

  group('report', () {
    test('sums up the run in English', () async {
      connectedWith();
      when(probe.udp()).thenAnswer((_) async => throw const NoUdpReplyException());
      when(dnsStore.appliedBlocker).thenReturn(BlockerType.malware);

      await store.run();

      expect(store.report(), '''
Mysterium VPN diagnostics
time: 2026-12-30T10:00:00.000Z
app: 3.0.0 (42)
device: Pixel 9, Android 16
network: wifi
country: LT
protocol: wireguard
vpn: connected
exit: DE
session: a1b2
blocker: malware
api: 0.570

internet: passed (internetUp), 11 ms
dns: passed (dnsUp), 12 ms
udp: info (notChecked), no reply
api: passed (apiUp), 14 ms
liveUpdates: passed (liveUpdatesUp)
tunnel: passed (tunnelUp), 80 ms
vpnPermission: passed (vpnPermissionGranted)
account: passed (signedIn)
subscription: passed (subscriptionActive)
appVersion: passed (appVersionLatest)
notifications: passed (notificationsOn)
clock: passed (clockRight)''');
    });

    test('tells a VPN that was still connecting from one that is off', () async {
      when(vpnStore.vpnStatus).thenReturn(VpnConnectionStatus.connecting);
      when(probe.api()).thenAnswer((_) async {
        when(vpnStore.vpnStatus).thenReturn(VpnConnectionStatus.disconnected);
        throw apiException(answered: false);
      });

      await store.run();

      final report = store.report();
      expect(report, contains('\nvpn: connecting\n'));
      expect(report, contains('\ntunnel: info (tunnelOff)\n'));
      expect(report, isNot(contains('session: ')));
    });

    test('names the reason of a request that got no answer', () async {
      when(probe.api()).thenAnswer((_) async => throw apiException(answered: false));

      await store.run();

      expect(store.report(), contains('api: failed (apiUnreachable), unreachable\n'));
    });

    test('never holds an address, not even from an error', () async {
      connectedWith(tunnelled: (elapsed: Duration.zero, ip: _homeIp, error: null));
      when(probe.internet())
          .thenAnswer((_) async => throw const SocketException('to $_homeIp failed'));
      when(probe.dns()).thenAnswer((_) async => throw Exception('from $_homeIp'));
      when(probe.api()).thenAnswer((_) async => throw apiException(answered: true));

      await store.run();

      final report = store.report();
      expect(report, contains('api: failed (apiError), unavailable 503'));
      expect(report, isNot(matches(RegExp(r'\d+\.\d+\.\d+\.\d+'))));
      expect(report, isNot(contains('Vilnius')));
    });
  });

  group('analytics', () {
    test('logs what a run found', () async {
      when(probe.udp()).thenAnswer((_) async => throw const NoUdpReplyException());
      when(updateAvailableStore.appUpdateAvailable).thenReturn(true);
      when(vpnStore.isTunnelConfigured()).thenAnswer((_) async => false);

      await store.run();

      verify(
        analyticsStore.logEvent(
          AnalyticsEvent.diagnosticsCompleted,
          parameters: {
            'failed': 'udp',
            'warnings': 'vpnPermission,appVersion',
            'protocol': 'wireguard',
            'connected': false,
            'internet_ms': 11,
            'api_ms': 14,
          },
        ),
      ).called(1);
    });

    test('logs a copied report', () {
      store.onReportCopied();

      verify(analyticsStore.logEvent(AnalyticsEvent.diagnosticsReportCopied)).called(1);
    });
  });
}
