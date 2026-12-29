import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/constants/constants.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/repositories/vpn/wireguard_repository.dart';
import 'package:vpn_api/vpn_api.dart';
import 'package:wireguard_dart/wireguard_dart.dart';

import '../support/mocks.dart';

void main() {
  late WireguardRepository repository;
  late MockWireguardDart mockService;
  late MockWireguardKeyRepository mockKeyService;
  late MockApiService mockApiService;
  late MockTalker mockLogger;
  late MockSplitTunnel mockSplitTunnel;

  final testKeyPair = KeyPair('pub', 'priv');

  setUp(() {
    mockService = MockWireguardDart();
    mockKeyService = MockWireguardKeyRepository();
    mockApiService = MockApiService();
    mockLogger = MockTalker();
    mockSplitTunnel = MockSplitTunnel();

    when(mockSplitTunnel.split(any)).thenAnswer((_) async => AppSplit.none);
    when(mockKeyService.getWireguardKey()).thenAnswer((_) async => testKeyPair);
    when(mockKeyService.regenerateWireguardKeys()).thenAnswer((_) async => testKeyPair);

    repository = WireguardRepository(
      service: mockService,
      wireguardKeyRepository: mockKeyService,
      splitTunnel: () => mockSplitTunnel,
      apiService: mockApiService,
      logger: mockLogger,
    );
  });

  group('WireguardRepository', () {
    test('init sets Wireguard key', () async {
      await repository.init();
      verify(mockKeyService.getWireguardKey()).called(1);
    });

    test('connect replaces private key and calls service.connect', () async {
      const config = 'cfg with %private_key%';
      await repository.init();

      when(mockService.connect(cfg: anyNamed('cfg'))).thenAnswer((_) async {});

      await repository.connect(config: config);

      verify(mockService.connect(cfg: 'cfg with priv')).called(1);
    });

    group('a failed key load', () {
      setUp(() {
        when(mockKeyService.getWireguardKey()).thenThrow(StateError('keychain locked'));
      });

      test('surfaces in connect instead of a null check', () async {
        await expectLater(
          repository.connect(config: 'cfg with %private_key%'),
          throwsA(
            isA<VpnConnectException>().having((e) => e.toString(), 'message', contains('keychain')),
          ),
        );
      });

      test('surfaces in fetchVpnConfig instead of a null check', () async {
        await expectLater(
          repository.fetchVpnConfig(
            countryOriginate: null,
            country: 'de',
            city: null,
            ipType: null,
            userIntent: null,
            cluster: null,
            resetConnection: null,
            dnsAddress: '1.1.1.1',
          ),
          throwsA(isA<StateError>()),
        );
      });

      test('is tolerated by init', () async {
        await expectLater(repository.init(), completes);
      });
    });

    test('connect rethrows TimeoutException without reporting it', () async {
      const config = 'cfg with %private_key%';
      await repository.init();

      when(mockService.connect(cfg: anyNamed('cfg'))).thenAnswer(
        (_) => Future.delayed(const Duration(seconds: 2), () => throw TimeoutException('timeout')),
      );

      await expectLater(repository.connect(config: config), throwsA(isA<TimeoutException>()));
      verifyNever(mockLogger.handle(any, any));
    });

    test('disconnect calls service if status is connected', () async {
      when(mockService.status()).thenAnswer((_) async => ConnectionStatus.connected);
      when(mockService.disconnect()).thenAnswer((_) async {});

      final result = await repository.disconnect();

      expect(result, isTrue);
      verify(mockService.disconnect()).called(1);
    });

    test('disconnect stops a tunnel that is still connecting', () async {
      when(mockService.status()).thenAnswer((_) async => ConnectionStatus.connecting);
      when(mockService.disconnect()).thenAnswer((_) async {});

      expect(await repository.disconnect(), isTrue);
      verify(mockService.disconnect()).called(1);
    });

    test('disconnect returns false if not connected', () async {
      when(mockService.status()).thenAnswer((_) async => ConnectionStatus.disconnected);

      final result = await repository.disconnect();

      expect(result, isFalse);
      verifyNever(mockService.disconnect());
    });

    test('notifyApiVpnDisconnected calls api if key initialized', () async {
      await repository.init();

      await repository.notifyApiVpnDisconnected();

      // Bounded, so a late one cannot end the session that follows.
      verify(mockApiService.disconnect(within: const Duration(seconds: 5))).called(1);
    });

    test('setupTunnel calls service.setupTunnel', () async {
      when(
        mockService.setupTunnel(
          bundleId: anyNamed('bundleId'),
          win32ServiceName: anyNamed('win32ServiceName'),
          tunnelName: anyNamed('tunnelName'),
        ),
      ).thenAnswer((_) async {});

      await repository.setupTunnel();

      verify(
        mockService.setupTunnel(
          bundleId: anyNamed('bundleId'),
          win32ServiceName: anyNamed('win32ServiceName'),
          tunnelName: anyNamed('tunnelName'),
        ),
      ).called(1);
    });

    test('removeTunnelConfiguration calls service.removeTunnelConfiguration', () async {
      when(
        mockService.removeTunnelConfiguration(
          bundleId: anyNamed('bundleId'),
          tunnelName: anyNamed('tunnelName'),
        ),
      ).thenAnswer((_) async {});

      await repository.removeTunnelConfiguration();

      verify(
        mockService.removeTunnelConfiguration(
          bundleId: anyNamed('bundleId'),
          tunnelName: anyNamed('tunnelName'),
        ),
      ).called(1);
    });

    test('isTunnelConfigured collapses concurrent calls onto one', () async {
      final check = Completer<bool>();
      when(
        mockService.checkTunnelConfiguration(
          bundleId: anyNamed('bundleId'),
          tunnelName: anyNamed('tunnelName'),
        ),
      ).thenAnswer((_) => check.future);

      final first = repository.isTunnelConfigured();
      final second = repository.isTunnelConfigured();
      check.complete(true);

      expect(await Future.wait([first, second]), [true, true]);
      verify(
        mockService.checkTunnelConfiguration(
          bundleId: anyNamed('bundleId'),
          tunnelName: anyNamed('tunnelName'),
        ),
      ).called(1);
    });

    test('isTunnelConfigured calls service.checkTunnelConfiguration', () async {
      when(
        mockService.checkTunnelConfiguration(
          bundleId: anyNamed('bundleId'),
          tunnelName: anyNamed('tunnelName'),
        ),
      ).thenAnswer((_) async => true);

      final result = await repository.isTunnelConfigured();

      expect(result, isTrue);
      verify(
        mockService.checkTunnelConfiguration(
          bundleId: anyNamed('bundleId'),
          tunnelName: anyNamed('tunnelName'),
        ),
      ).called(1);
    });

    test('currentStatus returns mapped VpnConnectionStatus', () async {
      when(mockService.status()).thenAnswer((_) async => ConnectionStatus.connected);

      final status = await repository.currentStatus();

      expect(status, VpnConnectionStatus.connected);
    });

    test('statusStream maps service statusStream', () async {
      when(mockService.statusStream()).thenAnswer((_) => Stream.value(ConnectionStatus.connected));

      final stream = repository.statusStream();

      expectLater(stream, emits(VpnConnectionStatus.connected));
    });

    test('fetchVpnConfig calls apiService.fetchVpnConfig', () async {
      final response = WireguardConnectResponse(wgConfig: 'cfg', hash: 'hash', id: 'id');
      await repository.init();

      when(mockApiService.fetchVpnConfig(request: anyNamed('request')))
          .thenAnswer((_) async => response);

      final config = await repository.fetchVpnConfig(
        countryOriginate: 'US',
        country: 'US',
        city: 'NY',
        ipType: 'residential',
        userIntent: 'bestSpeed',
        cluster: 'cluster1',
        resetConnection: false,
        dnsAddress: '1.1.1.1',
      );

      expect(config.config, 'cfg');
    });

    test('fetchVpnConfig passes targetIp into the request', () async {
      final response = WireguardConnectResponse(wgConfig: 'cfg', hash: 'hash', id: 'id');
      await repository.init();

      WireguardConnectRequest? captured;
      when(mockApiService.fetchVpnConfig(request: anyNamed('request')))
          .thenAnswer((invocation) async {
            captured = invocation.namedArguments[#request] as WireguardConnectRequest;
            return response;
          });

      await repository.fetchVpnConfig(
        countryOriginate: 'US',
        country: 'US',
        city: 'NY',
        ipType: 'residential',
        userIntent: null,
        cluster: null,
        resetConnection: false,
        dnsAddress: '1.1.1.1',
        targetIp: '5.5.5.5',
      );

      expect(captured?.targetIp, '5.5.5.5');
    });

    test('resetApp calls correct methods depending on platform', () async {
      // Setup for Windows platform simulation
      when(
        mockService.checkTunnelConfiguration(
          bundleId: anyNamed('bundleId'),
          tunnelName: anyNamed('tunnelName'),
        ),
      ).thenAnswer((_) async => true);
      when(
        mockService.removeTunnelConfiguration(
          bundleId: anyNamed('bundleId'),
          tunnelName: anyNamed('tunnelName'),
        ),
      ).thenAnswer((_) async {});

      // For simplicity, we only test that it calls removeTunnelConfiguration
      await repository.resetApp();

      verify(
        mockService.removeTunnelConfiguration(
          bundleId: anyNamed('bundleId'),
          tunnelName: anyNamed('tunnelName'),
        ),
      ).called(1);
    });
  });

  group('split tunneling', () {
    const plain = '[Interface]\nPrivateKey = %private_key%\n';
    const split = AppSplit(mode: SplitTunnelMode.exclude, apps: ['com.a', 'com.b']);

    Future<VpnConfig> fetchConfig() {
      when(
        mockApiService.fetchVpnConfig(request: anyNamed('request')),
      ).thenAnswer((_) async => WireguardConnectResponse(wgConfig: plain, hash: 'hash', id: 'id'));
      return repository.fetchVpnConfig(
        countryOriginate: null,
        country: 'de',
        city: null,
        ipType: null,
        userIntent: null,
        cluster: null,
        resetConnection: false,
        dnsAddress: '1.1.1.1',
      );
    }

    // The request ends the session a running tunnel uses, so nothing slow may follow it.
    test('the request waits until the split is known, which comes with the config', () async {
      final answer = Completer<AppSplit>();
      when(mockSplitTunnel.split(ProtocolType.wireguard)).thenAnswer((_) => answer.future);

      final config = fetchConfig();
      await pumpEventQueue();
      verifyNever(mockApiService.fetchVpnConfig(request: anyNamed('request')));

      answer.complete(split);
      expect((await config).split, split);
      expect((await config).config, plain);
    });

    // A connect that timed out here, or outlives the app, can still succeed.
    test('the split of a tunnel is reported before it comes up', () async {
      await repository.connect(config: plain, split: split);
      verifyInOrder([
        mockSplitTunnel.onTunnelStart(split),
        mockService.connect(
          cfg: '[Interface]\nExcludedApplications = com.a, com.b\nPrivateKey = priv\n',
        ),
      ]);

      await repository.connect(config: plain);
      verifyInOrder([
        mockSplitTunnel.onTunnelStart(AppSplit.none),
        mockService.connect(cfg: '[Interface]\nPrivateKey = priv\n'),
      ]);
    });

    // Its service can still refuse a split after the start was accepted.
    group('on Windows', () {
      late StreamController<ConnectionStatus> statuses;

      setUp(() {
        debugDefaultTargetPlatformOverride = TargetPlatform.windows;
        statuses = StreamController<ConnectionStatus>.broadcast();
        when(mockService.statusStream()).thenAnswer((_) => statuses.stream);
        when(mockService.status()).thenAnswer((_) async => ConnectionStatus.connecting);
      });

      tearDown(() async {
        debugDefaultTargetPlatformOverride = null;
        await statuses.close();
      });

      test('a connect waits until the tunnel is up', () async {
        var done = false;
        final connecting = repository.connect(config: plain, split: split).then((_) => done = true);
        await pumpEventQueue();
        statuses.add(ConnectionStatus.connecting);
        await pumpEventQueue();
        expect(done, isFalse);

        statuses.add(ConnectionStatus.connected);
        await connecting;
        expect(statuses.hasListener, isFalse);
      });

      Future<void> expectStopped(int exitCode, Matcher error) async {
        final failed = expectLater(repository.connect(config: plain, split: split), throwsA(error));
        await pumpEventQueue();
        final message = 'The tunnel service stopped with its own error $exitCode';
        statuses
          ..add(ConnectionStatus.connecting)
          ..addError(PlatformException(code: 'SERVICE_FAILED', message: message))
          ..add(ConnectionStatus.disconnected);
        await failed;
      }

      test('a refused split fails the connect and says why', () async {
        await expectStopped(
          100,
          isA<SplitTunnelRefusedException>().having((e) => e.message, 'reason', contains('100')),
        );
      });

      test('a service that stopped for another reason is not about the split', () async {
        await expectStopped(
          10,
          allOf(isA<VpnConnectException>(), isNot(isA<SplitTunnelRefusedException>())),
        );
      });

      // Windows tells that the service stopped ahead of the plugin's answer.
      test('the reason why a service did not start is kept', () async {
        final answer = Completer<void>();
        when(mockService.connect(cfg: anyNamed('cfg'))).thenAnswer((_) => answer.future);
        final failed = expectLater(
          repository.connect(config: plain, split: split),
          throwsA(isA<VpnConnectException>().having((e) => e.message, 'message', contains('1053'))),
        );
        await pumpEventQueue();
        statuses
          ..add(ConnectionStatus.connecting)
          ..add(ConnectionStatus.disconnected);
        await pumpEventQueue();
        answer.completeError(PlatformException(code: 'SERVICE_EXCEPTION', message: 'error 1053'));
        await failed;
      });

      test('a service that stopped is a failure without an answer too', () {
        when(mockService.connect(cfg: anyNamed('cfg'))).thenAnswer((_) => Completer<void>().future);
        FakeAsync().run((async) {
          Object? error;
          repository.connect(config: plain, split: split).catchError((Object e) => error = e);
          async.flushMicrotasks();
          statuses
            ..add(ConnectionStatus.connecting)
            ..add(ConnectionStatus.disconnected);
          async.elapse(const Duration(seconds: 1));

          expect(error, isA<VpnConnectException>());
        });
      });

      test('a teardown while the tunnel is coming up is a cancellation', () async {
        when(mockService.disconnect())
            .thenAnswer((_) async => statuses.add(ConnectionStatus.disconnected));
        final cancelled = expectLater(
          repository.connect(config: plain, split: split),
          throwsA(isA<OperationCancelledException>()),
        );
        await pumpEventQueue();
        statuses.add(ConnectionStatus.connecting);

        expect(await repository.disconnect(), isTrue);
        await cancelled;
      });

      // A service that is starting takes no stop, so it would come up after an error.
      test('a slow start is left to itself', () {
        FakeAsync().run((async) {
          var done = false;
          repository.connect(config: plain, split: split).then((_) => done = true).ignore();
          async.flushMicrotasks();
          statuses.add(ConnectionStatus.connecting);
          async.elapse(const Duration(seconds: vpnConnectionTimeoutSeconds - 1));
          expect(done, isFalse);

          async.elapse(const Duration(seconds: 2));
          expect(done, isTrue);
          verifyNever(mockService.disconnect());
        });
      });

      test('a start that Windows does not answer times out', () {
        when(mockService.connect(cfg: anyNamed('cfg'))).thenAnswer((_) => Completer<void>().future);
        FakeAsync().run((async) {
          Object? error;
          repository.connect(config: plain, split: split).catchError((Object e) => error = e);
          async.elapse(const Duration(seconds: vpnConnectionTimeoutSeconds + 1));

          expect(error, isA<TimeoutException>());
        });
      });

      test('without a split the start is enough, as before', () async {
        await repository.connect(config: plain);
        verify(mockService.connect(cfg: anyNamed('cfg'))).called(1);
      });

      // The plugin's stream takes the events away from the one it gave out before.
      test('the wait does not take the status away from other listeners', () async {
        final seen = <VpnConnectionStatus>[];
        final others = repository.statusStream().listen(seen.add);
        final connecting = repository.connect(config: plain, split: split);
        await pumpEventQueue();
        statuses.add(ConnectionStatus.connected);
        await connecting;
        statuses.add(ConnectionStatus.disconnected);
        await pumpEventQueue();

        expect(seen, [VpnConnectionStatus.connected, VpnConnectionStatus.disconnected]);
        verify(mockService.statusStream()).called(1);
        await others.cancel();
      });
    });
  });

  group('tunnelStatistics', () {
    test('maps the plugin counters onto TunnelStats', () async {
      when(mockService.getTunnelStatistics()).thenAnswer(
        (_) async => const TunnelStatistics(
          totalDownload: 54321,
          totalUpload: 12345,
          latestHandshake: 1756000000000,
        ),
      );

      final stats = await repository.tunnelStatistics();

      expect(stats!.totalDownload, 54321);
      expect(stats.totalUpload, 12345);
      expect(stats.latestHandshake, DateTime.fromMillisecondsSinceEpoch(1756000000000));
    });

    test('maps a never-handshaked tunnel to a null handshake', () async {
      when(mockService.getTunnelStatistics()).thenAnswer(
        (_) async => const TunnelStatistics(totalDownload: 1, totalUpload: 2, latestHandshake: 0),
      );

      expect((await repository.tunnelStatistics())!.latestHandshake, isNull);
    });

    test('returns null when the plugin has nothing to report', () async {
      when(mockService.getTunnelStatistics()).thenAnswer((_) async => null);

      expect(await repository.tunnelStatistics(), isNull);
    });

    // Not folded into the null above: a read that failed and a platform that
    // reported nothing are different diagnoses, and callers map them apart.
    test('rethrows a plugin failure rather than reporting nothing', () async {
      when(mockService.getTunnelStatistics()).thenThrow(Exception('boom'));

      await expectLater(repository.tunnelStatistics(), throwsA(isA<Exception>()));
    });

    test('rethrows MissingPluginException so the caller can stop polling', () async {
      when(mockService.getTunnelStatistics()).thenThrow(MissingPluginException());

      expect(repository.tunnelStatistics(), throwsA(isA<MissingPluginException>()));
    });
  });
}
