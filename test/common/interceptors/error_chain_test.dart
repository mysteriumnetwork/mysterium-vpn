import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
import 'package:mysterium_vpn/common/interceptors/api_errors.dart';
import 'package:mysterium_vpn/common/interceptors/connection_errors.dart';

import '../../support/fake_connectivity.dart';
import '../../support/stub_http_adapter.dart';

class _ErrorRecorder extends Interceptor {
  final errors = <DioException>[];

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    errors.add(err);
    handler.next(err);
  }
}

void main() {
  setUp(installFakeConnectivity);

  Dio dioWith(List<Interceptor> interceptors, StubHttpAdapter adapter) => Dio()
    ..httpClientAdapter = adapter
    ..interceptors.addAll(interceptors);

  Future<ApiException> failure(Dio dio) async {
    try {
      await dio.get<void>('/x');
    } on ApiException catch (e) {
      return e;
    }
    fail('expected an ApiException');
  }

  final refused = StubHttpAdapter(
    (o) => throw DioException.connectionError(requestOptions: o, reason: 'refused'),
  );

  group('later interceptors still see mapped errors', () {
    test('after ConnectionErrorsInterceptor', () async {
      final recorder = _ErrorRecorder();
      await failure(dioWith([ConnectionErrorsInterceptor(), recorder], refused));

      expect(recorder.errors.single, isA<ApiException>());
    });

    test('after ApiErrorsInterceptor', () async {
      final recorder = _ErrorRecorder();
      final adapter = StubHttpAdapter((_) async => jsonResponse('{"status":503}', 503));
      await failure(dioWith([ApiErrorsInterceptor(), recorder], adapter));

      expect(recorder.errors.single, isA<ApiException>());
    });

    test('through the whole chain, keeping the first mapping', () async {
      final recorder = _ErrorRecorder();
      final error = await failure(
        dioWith([ConnectionErrorsInterceptor(), ApiErrorsInterceptor(), recorder], refused),
      );

      expect(error.code, 1);
      expect(recorder.errors.single, same(error));
    });
  });

  group('ConnectionErrorsInterceptor kinds', () {
    test('no connectivity is offline, stopped before dispatch', () async {
      installFakeConnectivity(results: const [ConnectivityResult.none]);
      final error = await failure(dioWith([ConnectionErrorsInterceptor()], refused));

      expect(error.kind, ApiErrorKind.offline);
      expect(error.code, 0);
    });

    test('a connection error is unreachable', () async {
      final error = await failure(dioWith([ConnectionErrorsInterceptor()], refused));

      expect(error.kind, ApiErrorKind.unreachable);
      expect(error.code, 1);
      // Analytics sends message; the transport detail would split it per host.
      expect(error.message, 'Server unreachable');
    });

    test('a timeout is left to ApiErrorsInterceptor', () async {
      // The Notifier chain has no ApiErrorsInterceptor and tells timeouts apart by type.
      final timedOut = StubHttpAdapter(
        (o) => throw DioException(requestOptions: o, type: DioExceptionType.receiveTimeout),
      );

      await expectLater(
        dioWith([ConnectionErrorsInterceptor()], timedOut).get<void>('/x'),
        throwsA(
          isA<DioException>()
              .having((e) => e, 'error', isNot(isA<ApiException>()))
              .having((e) => e.type, 'type', DioExceptionType.receiveTimeout),
        ),
      );
    });
  });

  group('ApiErrorsInterceptor kinds', () {
    Future<ApiException> answered(ResponseBody body) =>
        failure(dioWith([ApiErrorsInterceptor()], StubHttpAdapter((_) async => body)));

    for (final (name, type, error) in [
      ('a connect timeout', DioExceptionType.connectionTimeout, null),
      ('a send timeout', DioExceptionType.sendTimeout, null),
      ('a receive timeout', DioExceptionType.receiveTimeout, null),
      ('a failed TLS handshake', DioExceptionType.unknown, const HandshakeException('reset')),
    ]) {
      test('$name is unreachable, not a server error', () async {
        final failing = StubHttpAdapter(
          (o) => throw DioException(requestOptions: o, type: type, error: error),
        );
        final mapped = await failure(dioWith([ApiErrorsInterceptor()], failing));

        expect(mapped.kind, ApiErrorKind.unreachable);
        expect(mapped.code, 1);
      });
    }

    test('a 503 is unavailable', () async {
      final error = await answered(jsonResponse('{"status":503}', 503));

      expect(error.kind, ApiErrorKind.unavailable);
      expect(error.serverMessage, isNull);
    });

    test('a 503 in the body is unavailable', () async {
      final error = await answered(jsonResponse('{"status":503}', 500));

      expect(error.kind, ApiErrorKind.unavailable);
    });

    test('HTTP 429 and the backend 4029 are too many requests', () async {
      final http = await answered(jsonResponse('{}', 429));
      final backend = await answered(
        jsonResponse('{"error":{"code":"4029","message":"Slow down"}}', 400),
      );

      expect(http.kind, ApiErrorKind.tooManyRequests);
      expect(backend.kind, ApiErrorKind.tooManyRequests);
    });

    test('a non-JSON 429 is too many requests too', () async {
      final error = await answered(ResponseBody.fromString('Too Many Requests', 429));

      expect(error.kind, ApiErrorKind.tooManyRequests);
    });

    test('a body without an error key is a server error with no message', () async {
      final error = await answered(jsonResponse('{"detail":"x"}', 500));

      expect(error.kind, ApiErrorKind.server);
      expect(error.serverMessage, isNull);
    });

    test('a non-JSON failure is a server error with no message', () async {
      final error = await answered(ResponseBody.fromString('Bad Gateway', 502));

      expect(error.kind, ApiErrorKind.server);
      expect(error.serverMessage, isNull);
      expect(error.code, 502);
    });

    test('a server-provided message is kept', () async {
      final error = await answered(
        jsonResponse('{"error":{"code":"4001","message":"Plan expired"}}', 400),
      );

      expect(error.kind, ApiErrorKind.server);
      expect(error.serverMessage, 'Plan expired');
      expect(error.code, 4001);
      expect(error.errorCode, '4001');
    });

    test('the reason of a shared code is kept', () async {
      final error = await answered(
        jsonResponse('{"error":{"code":"2332","reason":"city_unavailable","message":"Gone"}}', 500),
      );

      expect(error.code, 2332);
      expect(error.reason, 'city_unavailable');
    });

    for (final body in [
      '{"error":{"code":"2332","message":"Gone"}}',
      '{"error":{"code":"2332","reason":null}}',
      '{"error":{"code":"2332","reason":7}}',
      '{"error":"2332"}',
      '{}',
    ]) {
      test('$body carries no reason', () async {
        expect((await answered(jsonResponse(body, 500))).reason, isNull);
      });
    }

    test('a server message that is not text is ignored', () async {
      final error = await answered(jsonResponse('{"error":{"message":42}}', 400));

      expect(error.serverMessage, isNull);
    });

    test('a blank server message is ignored', () async {
      final error = await answered(jsonResponse('{"error":{"code":"4001","message":" "}}', 400));

      expect(error.serverMessage, isNull);
    });
  });
}
