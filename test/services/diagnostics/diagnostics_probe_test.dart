import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
import 'package:mysterium_vpn/common/interceptors/retry_request.dart';
import 'package:mysterium_vpn/services/services.dart';
import 'package:vpn_api/vpn_api.dart' show Healthcheck200Response;

import '../../support/loopback_tls.dart';
import '../../support/mocks.dart';

void main() {
  final loopback = InternetAddress.loopbackIPv4;

  NetworkDiagnosticsProbe createProbe({
    MockInfrastructure? api,
    Future<String> Function()? apiHost,
    List<String> internetHosts = const ['127.0.0.1'],
    int port = 1,
    Duration timeout = const Duration(seconds: 2),
    Duration stunWait = const Duration(milliseconds: 100),
    Future<List<InternetAddress>> Function(String host) resolve = InternetAddress.lookup,
  }) => NetworkDiagnosticsProbe(
    api ?? MockInfrastructure(),
    apiHost: apiHost ?? () async => 'localhost',
    internetHosts: internetHosts,
    internetPort: port,
    stunHost: '127.0.0.1',
    stunPort: port,
    timeout: timeout,
    apiTimeout: timeout,
    stunWait: stunWait,
    resolve: resolve,
  );

  /// Answers each datagram with what [reply] returns for it and its number.
  Future<int> startUdpServer(List<int>? Function(List<int> request, int number) reply) async {
    final server = await RawDatagramSocket.bind(loopback, 0);
    addTearDown(server.close);
    var number = 0;
    server.listen((event) {
      final datagram = event == RawSocketEvent.read ? server.receive() : null;
      if (datagram == null) {
        return;
      }
      if (reply(datagram.data, ++number) case final data?) {
        server.send(data, datagram.address, datagram.port);
      }
    });
    return server.port;
  }

  Future<int> closedPort() async {
    final server = await ServerSocket.bind(loopback, 0);
    final port = server.port;
    await server.close();
    return port;
  }

  group('internet', () {
    test('times the handshake with the first host to answer', () async {
      final server = await bindLoopbackTls();
      addTearDown(server.close);
      server.listen((socket) => socket.destroy(), onError: (Object _) {});

      final probe = createProbe(internetHosts: ['invalid.invalid', '127.0.0.1'], port: server.port);

      expect(await probe.internet(), greaterThan(Duration.zero));
    });

    // As VLESS does on the device, whether or not its tunnel works.
    for (final (name, onConnect) in [
      ('stays silent', (Socket _) {}),
      ('closes it', (Socket socket) => socket.destroy()),
    ]) {
      test('fails when something accepts the connection and $name', () async {
        final server = await ServerSocket.bind(loopback, 0);
        addTearDown(server.close);
        server.listen(onConnect);

        final probe = createProbe(port: server.port, timeout: const Duration(milliseconds: 200));

        await expectLater(probe.internet(), throwsException);
      });
    }

    test('fails once every host has failed', () async {
      final probe = createProbe(
        internetHosts: ['127.0.0.1', '127.0.0.1'],
        port: await closedPort(),
      );

      await expectLater(probe.internet(), throwsA(isA<SocketException>()));
    });
  });

  group('dns', () {
    test('times a lookup', () async {
      expect(await createProbe().dns(), greaterThan(Duration.zero));
    });

    test('fails when the host has no address', () async {
      final probe = createProbe(apiHost: () async => 'invalid.invalid');

      await expectLater(
        probe.dns(),
        throwsA(anyOf(isA<SocketException>(), isA<TimeoutException>())),
      );
    });

    test('looks up the host in use at the time', () async {
      final looked = <String>[];
      var host = 'api.example';
      final probe = createProbe(
        apiHost: () async => host,
        resolve: (it) async {
          looked.add(it);
          return [loopback];
        },
      );

      await probe.dns();
      host = 'backup.example';
      await probe.dns();

      expect(looked, ['api.example', 'backup.example']);
    });
  });

  group('udp', () {
    // A success header followed by the request's own cookie and transaction.
    List<int> answer(List<int> request) => [1, 1, 0, 0, ...request.sublist(4)];

    test('times the reply to its request', () async {
      final port = await startUdpServer((request, _) => answer(request));

      expect(await createProbe(port: port).udp(), greaterThan(Duration.zero));
    });

    test('asks again after a lost datagram', () async {
      final port = await startUdpServer((request, number) => number < 3 ? null : answer(request));

      final roundTrip = await createProbe(port: port).udp();

      // Timed from the third request, not from the first.
      expect(roundTrip, lessThan(const Duration(milliseconds: 100)));
    });

    test('tells when nothing answers', () async {
      var requests = 0;
      final port = await startUdpServer((_, number) {
        requests = number;
        return null;
      });

      await expectLater(createProbe(port: port).udp(), throwsA(isA<NoUdpReplyException>()));
      expect(requests, 3);
    });

    test('ignores a reply to someone else', () async {
      final port = await startUdpServer((_, _) => [1, 1, 0, 0, ...List.filled(16, 7)]);

      await expectLater(createProbe(port: port).udp(), throwsA(isA<NoUdpReplyException>()));
    });
  });

  test('a lookup that never ends is not a missing UDP reply', () async {
    var requests = 0;
    final port = await startUdpServer((_, number) {
      requests = number;
      return null;
    });
    final probe = createProbe(
      port: port,
      timeout: const Duration(milliseconds: 50),
      resolve: (_) => Completer<List<InternetAddress>>().future,
    );

    await expectLater(probe.udp(), throwsA(isA<TimeoutException>()));
    expect(requests, 0);
  });

  group('api', () {
    Response<Healthcheck200Response> response({String? date}) => Response(
      requestOptions: RequestOptions(),
      statusCode: 200,
      data: Healthcheck200Response(status: 'ok', version: '1.2.3', sha: 'abc'),
      headers: Headers.fromMap({
        if (date != null) HttpHeaders.dateHeader: [date],
      }),
    );

    test('reads the time and the version of the server, without retries', () async {
      final api = MockInfrastructure();
      when(api.healthcheck(extra: anyNamed('extra')))
          .thenAnswer((_) async => response(date: 'Wed, 30 Dec 2026 10:00:00 GMT'));

      final reply = await createProbe(api: api).api();

      expect(reply.serverTime, DateTime.utc(2026, 12, 30, 10));
      expect(reply.version, '1.2.3');
      verify(api.healthcheck(extra: kNoRetryExtra)).called(1);
    });

    for (final date in [null, 'yesterday']) {
      test('has no server time when the header is $date', () async {
        final api = MockInfrastructure();
        when(api.healthcheck(extra: anyNamed('extra')))
            .thenAnswer((_) async => response(date: date));

        expect((await createProbe(api: api).api()).serverTime, isNull);
      });
    }

    test('gives up on an API that never answers', () async {
      final api = MockInfrastructure();
      when(api.healthcheck(extra: anyNamed('extra')))
          .thenAnswer((_) => Completer<Response<Healthcheck200Response>>().future);

      await expectLater(
        createProbe(api: api, timeout: const Duration(milliseconds: 50)).api(),
        throwsA(isA<TimeoutException>()),
      );
    });
  });
}
