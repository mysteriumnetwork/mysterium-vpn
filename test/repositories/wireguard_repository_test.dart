import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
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

  final testKeyPair = KeyPair('pub', 'priv');

  setUp(() {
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

    // The stores of two sessions share the repository, and each answer can be late.
    group('an older start or stop leaves a newer start alone', () {
      late Completer<KeyPair> firstKey;

      setUp(() {
        firstKey = Completer();
        var loads = 0;
        when(mockKeyService.getWireguardKey())
            .thenAnswer((_) => ++loads == 1 ? firstKey.future : Future.value(testKeyPair));
        when(mockService.connect(cfg: anyNamed('cfg'))).thenAnswer((_) async {});
        when(mockService.disconnect()).thenAnswer((_) async {});
      });

      test('a start whose key is late', () async {
        final old = expectLater(
          repository.connect(config: 'old'),
          throwsA(isA<OperationCancelledException>()),
        );
        await repository.connect(config: 'new');
        firstKey.complete(testKeyPair);
        await old;

        expect(verify(mockService.connect(cfg: captureAnyNamed('cfg'))).captured, ['new']);
      });

      test('a stop whose lookup of the status is late', () async {
        firstKey.complete(testKeyPair);
        final lookup = Completer<ConnectionStatus>();
        when(mockService.status()).thenAnswer((_) => lookup.future);
        final stop = repository.disconnect();
        await repository.connect(config: 'new');
        lookup.complete(ConnectionStatus.connected);

        expect(await stop, false);
        verifyNever(mockService.disconnect());
      });

      test('a stop that called off a start before it', () async {
        final lookup = Completer<ConnectionStatus>();
        when(mockService.status()).thenAnswer((_) => lookup.future);
        final old = expectLater(
          repository.connect(config: 'old'),
          throwsA(isA<OperationCancelledException>()),
        );
        final stop = repository.disconnect();
        await old;
        await repository.connect(config: 'new');
        lookup.complete(ConnectionStatus.connected);

        // Its caller would take the new tunnel for down.
        expect(await stop, false);
        verifyNever(mockService.disconnect());
      });

      test('but a stop calls off a start that waits for the key', () async {
        when(mockService.status()).thenAnswer((_) async => ConnectionStatus.disconnected);
        final start = expectLater(
          repository.connect(config: 'cfg'),
          throwsA(isA<OperationCancelledException>()),
        );

        expect(await repository.disconnect(), true);
        firstKey.complete(testKeyPair);
        await start;
        verifyNever(mockService.connect(cfg: anyNamed('cfg')));
        expect(await repository.disconnect(), false);
      });

      test('a start whose key comes just before the newer one', () async {
        final old = expectLater(
          repository.connect(config: 'old'),
          throwsA(isA<OperationCancelledException>()),
        );
        firstKey.complete(testKeyPair);
        await repository.connect(config: 'new');
        await old;

        expect(verify(mockService.connect(cfg: captureAnyNamed('cfg'))).captured, ['new']);
      });

      test('but a stop calls off the newer of two that wait, and once', () async {
        when(mockKeyService.getWireguardKey()).thenAnswer((_) => firstKey.future);
        when(mockService.status()).thenAnswer((_) async => ConnectionStatus.disconnected);
        final starts = [
          for (final config in ['old', 'new'])
            expectLater(
              repository.connect(config: config),
              throwsA(isA<OperationCancelledException>()),
            ),
        ];
        await starts.first;

        expect(await Future.wait([repository.disconnect(), repository.disconnect()]), [
          true,
          false,
        ]);
        firstKey.complete(testKeyPair);
        await starts.last;
        verifyNever(mockService.connect(cfg: anyNamed('cfg')));
      });

      test('but a stop still takes down the tunnel before a start that only waits', () async {
        final lookup = Completer<ConnectionStatus>();
        when(mockService.status()).thenAnswer((_) => lookup.future);
        final stop = repository.disconnect();
        final start = repository.connect(config: 'new');
        lookup.complete(ConnectionStatus.connected);

        expect(await stop, true);
        verify(mockService.disconnect()).called(1);
        firstKey.complete(testKeyPair);
        await start;
        verify(mockService.connect(cfg: 'new')).called(1);
      });

      test('and a start that failed before it began is none to call off', () async {
        when(mockService.status()).thenAnswer((_) async => ConnectionStatus.disconnected);
        final start = expectLater(
          repository.connect(config: 'cfg'),
          throwsA(isA<VpnConnectException>()),
        );
        firstKey.completeError(StateError('keychain locked'));
        await start;

        expect(await repository.disconnect(), false);
      });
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
