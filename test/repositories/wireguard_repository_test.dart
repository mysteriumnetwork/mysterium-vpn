import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
import 'package:mysterium_vpn/repositories/settings/connection_settings_repository.dart';
import 'package:mysterium_vpn/repositories/vpn/wireguard_repository.dart';
import 'package:vpn_api/vpn_api.dart';
import 'package:wireguard_dart/wireguard_dart.dart';

import '../support/mocks.dart';
import '../support/test_prefs.dart';
import '../support/wireguard_configs.dart';

void main() {
  late WireguardRepository repository;
  late MockWireguardDart mockService;
  late MockWireguardKeyRepository mockKeyService;
  late MockApiService mockApiService;
  late MockTalker mockLogger;
  late ConnectionSettingsRepository settings;

  final testKeyPair = KeyPair('pub', 'priv');
  late bool serverSwapEnabled;

  // A second call stands for the app after a restart: same storage, nothing in memory.
  WireguardRepository buildRepository() => WireguardRepository(
    service: mockService,
    wireguardKeyRepository: mockKeyService,
    apiService: mockApiService,
    logger: mockLogger,
    settings: settings,
    serverSwapEnabled: () => serverSwapEnabled,
  );

  setUp(() async {
    serverSwapEnabled = true;
    mockService = MockWireguardDart();
    mockKeyService = MockWireguardKeyRepository();
    mockApiService = MockApiService();
    mockLogger = MockTalker();
    settings = LocalConnectionSettingsRepository(
      db: MockLocalDBService(),
      prefs: await initTestPrefs(),
    );

    when(mockKeyService.getWireguardKey()).thenAnswer((_) async => testKeyPair);
    when(mockKeyService.regenerateWireguardKeys()).thenAnswer((_) async => testKeyPair);

    repository = buildRepository();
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

    group('switchServer', () {
      Future<void> connectTo(String config) async {
        when(mockService.connect(cfg: anyNamed('cfg'))).thenAnswer((_) async {});
        await repository.connect(config: config);
      }

      void verifyNeverMoved() =>
          verifyNever(mockService.switchServer(cfg: anyNamed('cfg'), timeout: anyNamed('timeout')));

      setUp(() {
        when(mockService.switchServer(cfg: anyNamed('cfg'), timeout: anyNamed('timeout')))
            .thenAnswer((_) async => true);
      });

      test('moves the tunnel to the config with the key filled in, within 10 s', () async {
        await connectTo(gatewayConfig(testGatewayA));
        final next = gatewayConfig(testGatewayB);

        expect(await repository.switchServer(config: next), isTrue);

        verify(
          mockService.switchServer(
            cfg: next.replaceFirst('%private_key%', 'priv'),
            timeout: const Duration(seconds: 10),
          ),
        ).called(1);
      });

      test('is false where the platform cannot move a tunnel', () async {
        when(mockService.switchServer(cfg: anyNamed('cfg'), timeout: anyNamed('timeout')))
            .thenAnswer((_) async => false);
        await connectTo(gatewayConfig(testGatewayA));

        expect(await repository.switchServer(config: gatewayConfig(testGatewayB)), isFalse);
      });

      test('leaves the tunnel to a reconnect while the remote flag is off', () async {
        serverSwapEnabled = false;
        await connectTo(gatewayConfig(testGatewayA));

        expect(await repository.switchServer(config: gatewayConfig(testGatewayB)), isFalse);

        verifyNeverMoved();
      });

      test('lets a failed switch through for the caller to replace the tunnel', () async {
        when(mockService.switchServer(cfg: anyNamed('cfg'), timeout: anyNamed('timeout')))
            .thenThrow(PlatformException(code: 'switch', message: 'could not switch server'));
        await connectTo(gatewayConfig(testGatewayA));

        await expectLater(
          repository.switchServer(config: gatewayConfig(testGatewayB)),
          throwsA(isA<PlatformException>()),
        );
      });

      test('leaves a tunnel it did not bring up to a reconnect', () async {
        expect(await repository.switchServer(config: gatewayConfig(testGatewayB)), isFalse);

        verifyNeverMoved();
      });

      test('reconnects when the new config routes other addresses', () async {
        await connectTo(gatewayConfig(testGatewayA));
        final next = gatewayConfig(testGatewayB, leftOut: [...testBalancers, '192.0.2.3']);

        expect(await repository.switchServer(config: next), isFalse);

        verifyNeverMoved();
      });

      test('reconnects when the new config sets another resolver', () async {
        await connectTo(gatewayConfig(testGatewayA));
        final next = gatewayConfig(testGatewayB, dns: '192.0.2.53');

        expect(await repository.switchServer(config: next), isFalse);

        verifyNeverMoved();
      });

      test('checks a later switch against the routes the connect installed', () async {
        await connectTo(gatewayConfig(testGatewayA));
        await repository.switchServer(config: gatewayConfig(testGatewayB));
        final leavesOutB = gatewayConfig(testGatewayC, leftOut: [...testBalancers, testGatewayB]);

        expect(await repository.switchServer(config: leavesOutB), isFalse);

        verify(mockService.switchServer(cfg: anyNamed('cfg'), timeout: anyNamed('timeout')))
            .called(1);
      });

      test('reconnects after a disconnect', () async {
        await connectTo(gatewayConfig(testGatewayA));
        when(mockService.status()).thenAnswer((_) async => ConnectionStatus.connected);
        await repository.disconnect();

        expect(await repository.switchServer(config: gatewayConfig(testGatewayB)), isFalse);

        verifyNeverMoved();
      });

      test('reconnects after a connect that failed', () async {
        await connectTo(gatewayConfig(testGatewayA));
        when(mockService.connect(cfg: anyNamed('cfg'))).thenThrow(Exception('refused'));
        await expectLater(
          repository.connect(config: gatewayConfig(testGatewayB)),
          throwsA(isA<Exception>()),
        );

        expect(await repository.switchServer(config: gatewayConfig(testGatewayC)), isFalse);

        verifyNeverMoved();
      });

      test('moves a tunnel connected before the app restarted', () async {
        await connectTo(gatewayConfig(testGatewayA));
        repository = buildRepository();

        expect(await repository.switchServer(config: gatewayConfig(testGatewayB)), isTrue);
      });

      test('checks a tunnel from before a restart against the routes its connect set', () async {
        await connectTo(gatewayConfig(testGatewayA));
        repository = buildRepository();
        final next = gatewayConfig(testGatewayB, leftOut: [...testBalancers, '192.0.2.3']);

        expect(await repository.switchServer(config: next), isFalse);

        verifyNeverMoved();
      });

      test('reconnects after a restart that followed a disconnect', () async {
        await connectTo(gatewayConfig(testGatewayA));
        when(mockService.status()).thenAnswer((_) async => ConnectionStatus.connected);
        await repository.disconnect();
        repository = buildRepository();

        expect(await repository.switchServer(config: gatewayConfig(testGatewayB)), isFalse);

        verifyNeverMoved();
      });

      test('stores the connect config with the private key left as a placeholder', () async {
        await connectTo(gatewayConfig(testGatewayA));

        expect(settings.wireguardConnectConfig(), gatewayConfig(testGatewayA));
        expect(settings.wireguardConnectConfig(), contains('%private_key%'));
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
