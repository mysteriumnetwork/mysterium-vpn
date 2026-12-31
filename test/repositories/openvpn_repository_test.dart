import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
import 'package:mysterium_vpn/repositories/vpn/openvpn_repository.dart';
import 'package:openvpn_dart/vpn_statistics.dart';
import 'package:openvpn_dart/vpn_status.dart';

import '../support/mocks.dart';

void main() {
  late MockOpenVPNDart service;
  late MockApiService api;
  late MockTalker logger;
  late OpenVpnRepository repo;

  setUp(() {
    service = MockOpenVPNDart();
    api = MockApiService();
    logger = MockTalker();

    repo = OpenVpnRepository(service: service, apiService: api, logger: logger);
  });

  group('init / setupTunnel', () {
    test('init delegates to OpenVPNDart.initialize', () async {
      when(
        service.initialize(
          providerBundleIdentifier: anyNamed('providerBundleIdentifier'),
          localizedDescription: anyNamed('localizedDescription'),
        ),
      ).thenAnswer((_) async {});

      await repo.init();

      verify(
        service.initialize(
          providerBundleIdentifier: anyNamed('providerBundleIdentifier'),
          localizedDescription: anyNamed('localizedDescription'),
        ),
      ).called(1);
    });

    test('setupTunnel delegates to service and rethrows on error', () async {
      when(service.setupTunnel()).thenAnswer((_) async {});
      await repo.setupTunnel();
      verify(service.setupTunnel()).called(1);

      when(service.setupTunnel()).thenThrow(Exception('boom'));
      await expectLater(repo.setupTunnel(), throwsA(isA<Exception>()));
    });
  });

  group('connect', () {
    test('passes config through and resolves on success', () async {
      when(service.connect(any)).thenAnswer((_) async {});

      await repo.connect(config: 'remote example.com 1194\n');

      verify(service.connect('remote example.com 1194\n')).called(1);
    });

    test('wraps non-timeout errors in VpnConnectException', () async {
      when(service.connect(any)).thenThrow(Exception('connection refused'));

      await expectLater(repo.connect(config: 'cfg'), throwsA(isA<VpnConnectException>()));
    });

    // Android would report its end into the start, and the next stop would take that for its own.
    test('waits for the tunnel before it to be down', () {
      FakeAsync().run((async) {
        var status = ConnectionStatus.disconnecting;
        when(service.getVPNStatus()).thenAnswer((_) async => status);

        repo.connect(config: 'cfg');
        async.elapse(const Duration(milliseconds: 950));
        verifyNever(service.connect(any));
        status = ConnectionStatus.disconnected;
        async.elapse(const Duration(milliseconds: 100));

        verify(service.connect('cfg')).called(1);
      });
    });

    for (final (tunnel, status) in <(String, Future<ConnectionStatus> Function())>[
      ('goes on stopping', () async => ConnectionStatus.disconnecting),
      ('has a status that never comes', () => Completer<ConnectionStatus>().future),
    ]) {
      test('does not wait forever for one that $tunnel', () {
        FakeAsync().run((async) {
          when(service.getVPNStatus()).thenAnswer((_) => status());

          repo.connect(config: 'cfg');
          async.elapse(const Duration(milliseconds: 4900));
          verifyNever(service.connect(any));
          async.elapse(const Duration(milliseconds: 200));

          verify(service.connect('cfg')).called(1);
          clearInteractions(service);
          async.elapse(const Duration(seconds: 1));
          verifyNever(service.getVPNStatus());
        });
      });
    }
  });

  // The stores of two sessions share the repository, and each answer can be late.
  group('an older start or stop leaves a newer start alone', () {
    late Completer<ConnectionStatus> firstLookup;

    setUp(() {
      firstLookup = Completer();
      var lookups = 0;
      when(service.getVPNStatus()).thenAnswer(
        (_) => ++lookups == 1 ? firstLookup.future : Future.value(ConnectionStatus.disconnected),
      );
      when(service.connect(any)).thenAnswer((_) async {});
      when(service.disconnect()).thenAnswer((_) async {});
    });

    test('while both wait for the tunnel before them to be down', () {
      fakeAsync((async) {
        var status = ConnectionStatus.disconnecting;
        when(service.getVPNStatus()).thenAnswer((_) async => status);
        when(service.connect(any)).thenAnswer((_) async => status = ConnectionStatus.connecting);
        Object? ended;
        repo.connect(config: 'old').catchError((Object e) {
          ended = e;
        }).ignore();
        async.elapse(const Duration(milliseconds: 50));
        repo.connect(config: 'new').ignore();
        async.elapse(const Duration(milliseconds: 200));
        expect(ended, isA<OperationCancelledException>());
        verifyNever(service.connect(any));

        status = ConnectionStatus.disconnected;
        async.elapse(const Duration(seconds: 6));

        expect(verify(service.connect(captureAny)).captured, ['new']);
      });
    });

    test('a start whose lookup of the status is late', () async {
      final old = expectLater(
        repo.connect(config: 'old'),
        throwsA(isA<OperationCancelledException>()),
      );
      await repo.connect(config: 'new');
      firstLookup.complete(ConnectionStatus.disconnected);
      await old;

      expect(verify(service.connect(captureAny)).captured, ['new']);
    });

    test('a stop that called off a start before it', () async {
      final waiting = Completer<ConnectionStatus>();
      final lookup = Completer<ConnectionStatus>();
      final answers = [waiting.future, lookup.future];
      when(service.getVPNStatus()).thenAnswer(
        (_) => answers.isEmpty ? Future.value(ConnectionStatus.disconnected) : answers.removeAt(0),
      );
      final old = expectLater(
        repo.connect(config: 'old'),
        throwsA(isA<OperationCancelledException>()),
      );
      final stop = repo.disconnect();
      await old;
      await repo.connect(config: 'new');
      lookup.complete(ConnectionStatus.connected);

      // Its caller would take the new tunnel for down.
      expect(await stop, false);
      verifyNever(service.disconnect());
    });

    test('a stop whose lookup of the status is late', () async {
      final stop = repo.disconnect();
      await repo.connect(config: 'new');
      firstLookup.complete(ConnectionStatus.connected);

      expect(await stop, false);
      verifyNever(service.disconnect());
    });
  });

  for (final status in [ConnectionStatus.disconnecting, ConnectionStatus.connected]) {
    test(
      'a stop calls off a start that still waits, while the tunnel before is ${status.name}',
      () {
        fakeAsync((async) {
          final lookup = Completer<ConnectionStatus>();
          when(service.getVPNStatus()).thenAnswer((_) => lookup.future);
          when(service.disconnect()).thenAnswer((_) async {});
          Object? ended;
          repo.connect(config: 'cfg').catchError((Object e) {
            ended = e;
          }).ignore();
          bool? stopped;
          repo.disconnect().then((it) => stopped = it).ignore();
          lookup.complete(status);
          async.elapse(const Duration(seconds: 6));

          expect(stopped, true);
          expect(ended, isA<OperationCancelledException>());
          verifyNever(service.connect(any));
          if (status == ConnectionStatus.connected) {
            verify(service.disconnect()).called(1);
          } else {
            verifyNever(service.disconnect());
          }
        });
      },
    );
  }

  group('disconnect / status', () {
    test('disconnect short-circuits when not connected', () async {
      when(service.getVPNStatus()).thenAnswer((_) async => ConnectionStatus.disconnected);

      final result = await repo.disconnect();

      expect(result, isFalse);
      verifyNever(service.disconnect());
    });

    test('disconnect stops a tunnel that is still connecting', () async {
      var status = ConnectionStatus.connecting;
      when(service.getVPNStatus()).thenAnswer((_) async => status);
      when(service.disconnect()).thenAnswer((_) async => status = ConnectionStatus.disconnected);

      expect(await repo.disconnect(), isTrue);
      verify(service.disconnect()).called(1);
    });

    test('disconnect asks again when a tunnel goes on connecting', () {
      FakeAsync().run((async) {
        var status = ConnectionStatus.connecting;
        var listens = false;
        when(service.getVPNStatus()).thenAnswer((_) async => status);
        // As Android's plugin: it says `disconnecting`, and OpenVPN goes on until it listens.
        when(service.disconnect()).thenAnswer((_) async {
          status = ConnectionStatus.disconnecting;
          Timer(const Duration(milliseconds: 250), () {
            status = listens ? ConnectionStatus.disconnected : ConnectionStatus.connecting;
            listens = true;
          });
        });

        bool? stopped;
        repo.disconnect().then((value) => stopped = value);
        async.elapse(const Duration(milliseconds: 300));
        expect(stopped, isNull);
        async.elapse(const Duration(milliseconds: 800));

        expect(stopped, isTrue);
        expect(status, ConnectionStatus.disconnected);
        verify(service.disconnect()).called(2);
      });
    });

    test('disconnect does not take a report of the tunnel before for the end of this one', () {
      FakeAsync().run((async) {
        var status = ConnectionStatus.connecting;
        when(service.getVPNStatus()).thenAnswer((_) async => status);
        when(service.disconnect()).thenAnswer((_) async => status = ConnectionStatus.disconnecting);

        bool? stopped;
        repo.disconnect().then((value) => stopped = value);
        async.elapse(const Duration(milliseconds: 50));
        status = ConnectionStatus.disconnected;
        async.elapse(const Duration(milliseconds: 300));
        expect(stopped, isNull);
        status = ConnectionStatus.connecting;
        async.elapse(const Duration(milliseconds: 100));
        verify(service.disconnect()).called(2);

        status = ConnectionStatus.disconnected;
        async.elapse(const Duration(milliseconds: 300));
        expect(stopped, isNull);
        async.elapse(const Duration(milliseconds: 200));
        expect(stopped, isTrue);
      });
    });

    test('disconnect does not wait forever for a tunnel that goes on connecting', () {
      FakeAsync().run((async) {
        when(service.getVPNStatus()).thenAnswer((_) async => ConnectionStatus.connecting);

        bool? stopped;
        repo.disconnect().then((value) => stopped = value);
        async.elapse(const Duration(seconds: 11));

        expect(stopped, isTrue);
      });
    });

    test('disconnect leaves the next start alone', () {
      FakeAsync().run((async) {
        var status = ConnectionStatus.connecting;
        when(service.getVPNStatus()).thenAnswer((_) async => status);
        when(service.disconnect()).thenAnswer((_) async => status = ConnectionStatus.disconnecting);
        when(service.connect(any)).thenAnswer((_) async => status = ConnectionStatus.connecting);

        repo.disconnect();
        // Its looks fall between those of the stop.
        async.elapse(const Duration(milliseconds: 50));
        repo.connect(config: 'cfg');
        async.elapse(const Duration(milliseconds: 180));
        status = ConnectionStatus.disconnected;
        async.elapse(const Duration(seconds: 1));

        verify(service.connect('cfg')).called(1);
        verify(service.disconnect()).called(1);
        expect(status, ConnectionStatus.connecting);
      });
    });

    test('disconnect calls service.disconnect when connected', () async {
      when(service.getVPNStatus()).thenAnswer((_) async => ConnectionStatus.connected);

      final result = await repo.disconnect();

      expect(result, isTrue);
      verify(service.disconnect()).called(1);
    });

    // Quitting the app awaits this and then ends the process. Returning before
    // the plugin had stopped the tunnel left OpenVPN running after the app.
    test('disconnect completes only once the service has stopped the tunnel', () async {
      final stopped = Completer<void>();
      when(service.getVPNStatus()).thenAnswer((_) async => ConnectionStatus.connected);
      when(service.disconnect()).thenAnswer((_) => stopped.future);

      var completed = false;
      final pending = repo.disconnect().then((_) => completed = true);

      await pumpEventQueue();
      expect(completed, isFalse);

      stopped.complete();
      await pending;
      expect(completed, isTrue);
    });

    test('currentStatus maps ConnectionStatus → VpnConnectionStatus', () async {
      when(service.getVPNStatus()).thenAnswer((_) async => ConnectionStatus.connected);

      final status = await repo.currentStatus();

      expect(status, VpnConnectionStatus.connected);
    });

    test('isTunnelConfigured delegates to service', () async {
      when(service.checkTunnelConfiguration()).thenAnswer((_) async => true);
      expect(await repo.isTunnelConfigured(), isTrue);
    });

    test('isTunnelConfigured collapses concurrent calls onto one', () async {
      final check = Completer<bool>();
      when(service.checkTunnelConfiguration()).thenAnswer((_) => check.future);

      final first = repo.isTunnelConfigured();
      final second = repo.isTunnelConfigured();
      check.complete(true);

      expect(await Future.wait([first, second]), [true, true]);
      verify(service.checkTunnelConfiguration()).called(1);
    });

    test('isTunnelConfigured starts a new call once the previous one settled', () async {
      when(service.checkTunnelConfiguration()).thenAnswer((_) async => true);

      await repo.isTunnelConfigured();
      await repo.isTunnelConfigured();

      verify(service.checkTunnelConfiguration()).called(2);
    });

    test('removeTunnelConfiguration delegates and rethrows on error', () async {
      when(service.removeTunnelConfiguration()).thenAnswer((_) async {});
      await repo.removeTunnelConfiguration();

      when(service.removeTunnelConfiguration()).thenThrow(Exception('fail'));
      await expectLater(repo.removeTunnelConfiguration(), throwsA(isA<Exception>()));
    });
  });

  group('fetchVpnConfig', () {
    test('rethrows API errors', () async {
      when(api.fetchOpenVpnConfig(request: anyNamed('request'))).thenThrow(Exception('api'));

      await expectLater(
        repo.fetchVpnConfig(
          countryOriginate: null,
          country: null,
          city: null,
          ipType: null,
          userIntent: null,
          cluster: null,
          resetConnection: null,
          dnsAddress: '1.1.1.1',
        ),
        throwsA(isA<Exception>()),
      );
    });
  });

  group('BaseVpnRepository methods (inherited)', () {
    // Repositories rethrow without reporting; the store that catches decides.
    // Nothing waits on it, and a failure on a settling network is expected.
    test('notifyApiVpnDisconnected swallows errors as a warning', () async {
      when(api.disconnect(within: anyNamed('within'))).thenThrow(Exception('boom'));

      await expectLater(repo.notifyApiVpnDisconnected(), completes);
      verify(logger.warning(any, any, any)).called(1);
      verifyNever(logger.handle(any));
    });

    test('notifyApiVpnDisconnected ends even if the request never does', () {
      // The next connect waits on it, so it cannot depend on the HTTP layer.
      FakeAsync().run((async) {
        when(api.disconnect(within: anyNamed('within')))
            .thenAnswer((_) => Completer<void>().future);
        var done = false;
        repo.notifyApiVpnDisconnected().then((_) => done = true);

        async.elapse(const Duration(seconds: 5));
        expect(done, isFalse);
        async.elapse(const Duration(seconds: 2));
        expect(done, isTrue);
      });
    });

    test('udpBlockedCheck logs success info and leaves errors to the caller', () async {
      when(api.udpBlockedCheck()).thenAnswer((_) async {});
      await repo.udpBlockedCheck();
      verify(logger.info(any)).called(1);

      when(api.udpBlockedCheck()).thenThrow(TimeoutException('no STUN reply'));
      await expectLater(repo.udpBlockedCheck(), throwsA(isA<TimeoutException>()));
      verifyNever(logger.handle(any, any, any));
    });
  });

  group('tunnelStatistics', () {
    test('maps the plugin counters onto TunnelStats', () async {
      when(service.tunnelStatistics())
          .thenAnswer((_) async => const VPNStatistics(totalDownload: 54321, totalUpload: 12345));

      final stats = await repo.tunnelStatistics();

      expect(stats!.totalDownload, 54321);
      expect(stats.totalUpload, 12345);
      // OpenVPN has no handshake.
      expect(stats.latestHandshake, isNull);
    });

    test('returns null when the plugin has nothing to report', () async {
      when(service.tunnelStatistics()).thenAnswer((_) async => null);

      expect(await repo.tunnelStatistics(), isNull);
    });

    test('rethrows MissingPluginException so the caller can stop polling', () async {
      when(service.tunnelStatistics()).thenThrow(MissingPluginException());

      expect(repo.tunnelStatistics(), throwsA(isA<MissingPluginException>()));
    });

    // Not folded into a null: a read that failed and a platform that reported
    // nothing are different diagnoses, and tunnel health records them apart.
    test('rethrows a plugin failure rather than reporting nothing', () async {
      when(service.tunnelStatistics()).thenThrow(Exception('boom'));

      await expectLater(repo.tunnelStatistics(), throwsA(isA<Exception>()));
    });
  });
}
