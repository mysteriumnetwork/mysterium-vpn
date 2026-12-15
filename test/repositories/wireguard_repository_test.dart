import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/repositories/vpn/wireguard_key_repository.dart';
import 'package:mysterium_vpn/repositories/vpn/wireguard_repository.dart';
import 'package:mysterium_vpn/services/services.dart';
import 'package:talker/talker.dart';
import 'package:vpn_api/vpn_api.dart';
import 'package:wireguard_dart/wireguard_dart.dart';

import '../support/wireguard_configs.dart';
import 'wireguard_repository_test.mocks.dart';

@GenerateNiceMocks([
  MockSpec<WireguardDart>(),
  MockSpec<WireguardKeyRepository>(),
  MockSpec<ApiService>(),
  MockSpec<Talker>(),
])
void main() {
  late WireguardRepository repository;
  late MockWireguardDart mockService;
  late MockWireguardKeyRepository mockKeyService;
  late MockApiService mockApiService;
  late MockTalker mockLogger;

  final testKeyPair = KeyPair('pub', 'priv');
  late bool serverSwapEnabled;

  setUp(() {
    serverSwapEnabled = true;
    mockService = MockWireguardDart();
    mockKeyService = MockWireguardKeyRepository();
    mockApiService = MockApiService();
    mockLogger = MockTalker();

    when(mockKeyService.getWireguardKey()).thenAnswer((_) async => testKeyPair);
    when(mockKeyService.regenerateWireguardKeys()).thenAnswer((_) async => testKeyPair);

    repository = WireguardRepository(
      service: mockService,
      wireguardKeyRepository: mockKeyService,
      apiService: mockApiService,
      logger: mockLogger,
      serverSwapEnabled: () => serverSwapEnabled,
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

    test('connect rethrows TimeoutException without reporting it', () async {
      const config = 'cfg with %private_key%';
      await repository.init();

      when(mockService.connect(cfg: anyNamed('cfg'))).thenAnswer(
        (_) => Future.delayed(const Duration(seconds: 2), () => throw TimeoutException('timeout')),
      );

      await expectLater(repository.connect(config: config), throwsA(isA<TimeoutException>()));
      verifyNever(mockLogger.handle(any, any));
    });

    group('switchServer', () {
      const gatewayA = '203.0.113.10';
      const gatewayB = '198.51.100.7';
      const gatewayC = '192.0.2.200';

      Future<void> connectTo(String config) async {
        when(mockService.connect(cfg: anyNamed('cfg'))).thenAnswer((_) async {});
        await repository.connect(config: config);
      }

      setUp(() {
        when(mockService.switchServer(cfg: anyNamed('cfg'))).thenAnswer((_) async => true);
      });

      test('moves the tunnel to the config with the private key filled in', () async {
        await connectTo(gatewayConfig(gatewayA));
        final next = gatewayConfig(gatewayB);

        expect(await repository.switchServer(config: next), isTrue);

        verify(mockService.switchServer(cfg: next.replaceFirst('%private_key%', 'priv'))).called(1);
      });

      test('is false where the platform cannot move a tunnel', () async {
        when(mockService.switchServer(cfg: anyNamed('cfg'))).thenAnswer((_) async => false);
        await connectTo(gatewayConfig(gatewayA));

        expect(await repository.switchServer(config: gatewayConfig(gatewayB)), isFalse);
      });

      test('leaves the tunnel to a reconnect while the remote flag is off', () async {
        serverSwapEnabled = false;
        await connectTo(gatewayConfig(gatewayA));

        expect(await repository.switchServer(config: gatewayConfig(gatewayB)), isFalse);

        verifyNever(mockService.switchServer(cfg: anyNamed('cfg')));
      });

      test('lets a failed switch through for the caller to replace the tunnel', () async {
        when(mockService.switchServer(cfg: anyNamed('cfg')))
            .thenThrow(PlatformException(code: 'switch', message: 'could not switch server'));
        await connectTo(gatewayConfig(gatewayA));

        await expectLater(
          repository.switchServer(config: gatewayConfig(gatewayB)),
          throwsA(isA<PlatformException>()),
        );
      });

      test('leaves a tunnel it did not bring up to a reconnect', () async {
        expect(await repository.switchServer(config: gatewayConfig(gatewayB)), isFalse);

        verifyNever(mockService.switchServer(cfg: anyNamed('cfg')));
      });

      test('reconnects when the new config routes other addresses', () async {
        await connectTo(gatewayConfig(gatewayA));
        final next = gatewayConfig(gatewayB, leftOut: [...testBalancers, '192.0.2.3']);

        expect(await repository.switchServer(config: next), isFalse);

        verifyNever(mockService.switchServer(cfg: anyNamed('cfg')));
      });

      test('checks a later switch against the routes the connect installed', () async {
        await connectTo(gatewayConfig(gatewayA));
        await repository.switchServer(config: gatewayConfig(gatewayB));
        final leavesOutB = gatewayConfig(gatewayC, leftOut: [...testBalancers, gatewayB]);

        expect(await repository.switchServer(config: leavesOutB), isFalse);

        verify(mockService.switchServer(cfg: anyNamed('cfg'))).called(1);
      });

      test('reconnects after a disconnect', () async {
        await connectTo(gatewayConfig(gatewayA));
        when(mockService.status()).thenAnswer((_) async => ConnectionStatus.connected);
        await repository.disconnect();

        expect(await repository.switchServer(config: gatewayConfig(gatewayB)), isFalse);

        verifyNever(mockService.switchServer(cfg: anyNamed('cfg')));
      });

      test('reconnects after a connect that failed', () async {
        await connectTo(gatewayConfig(gatewayA));
        when(mockService.connect(cfg: anyNamed('cfg'))).thenThrow(Exception('refused'));
        await expectLater(
          repository.connect(config: gatewayConfig(gatewayB)),
          throwsA(isA<Exception>()),
        );

        expect(await repository.switchServer(config: gatewayConfig(gatewayC)), isFalse);

        verifyNever(mockService.switchServer(cfg: anyNamed('cfg')));
      });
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

    test('rateConnection calls apiService.rateConnection', () async {
      await repository.init();
      when(mockApiService.rateConnection(request: anyNamed('request'))).thenAnswer((_) async {});

      await repository.rateConnection(
        ipType: 'residential',
        country: 'US',
        feedback: 'good',
        reasons: 'reason',
        mode: RateConnectionMode.like,
      );

      verify(mockApiService.rateConnection(request: anyNamed('request'))).called(1);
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
