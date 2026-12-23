import 'dart:typed_data';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
import 'package:mysterium_vpn/common/interceptors/api_errors.dart';
import 'package:mysterium_vpn/common/interceptors/connection_errors.dart';

import '../../support/fake_connectivity.dart';

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.respond);

  final Future<ResponseBody> Function(RequestOptions options) respond;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => respond(options);

  @override
  void close({bool force = false}) {}
}

class _ErrorRecorder extends Interceptor {
  final errors = <DioException>[];

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    errors.add(err);
    handler.next(err);
  }
}

ResponseBody _json(String body, int status) => ResponseBody.fromString(
  body,
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

void main() {
  setUp(installFakeConnectivity);

  Dio dioWith(List<Interceptor> interceptors, _StubAdapter adapter) => Dio()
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

  final refused = _StubAdapter(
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
      final adapter = _StubAdapter((_) async => _json('{"status":503}', 503));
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
  });

  group('ApiErrorsInterceptor kinds', () {
    Future<ApiException> answered(ResponseBody body) =>
        failure(dioWith([ApiErrorsInterceptor()], _StubAdapter((_) async => body)));

    test('a 503 is unavailable', () async {
      final error = await answered(_json('{"status":503}', 503));

      expect(error.kind, ApiErrorKind.unavailable);
      expect(error.serverMessage, isNull);
    });

    test('a 503 in the body is unavailable', () async {
      final error = await answered(_json('{"status":503}', 500));

      expect(error.kind, ApiErrorKind.unavailable);
    });

    test('HTTP 429 and the backend 4029 are too many requests', () async {
      final http = await answered(_json('{}', 429));
      final backend = await answered(_json('{"error":{"code":"4029","message":"Slow down"}}', 400));

      expect(http.kind, ApiErrorKind.tooManyRequests);
      expect(backend.kind, ApiErrorKind.tooManyRequests);
    });

    test('a non-JSON 429 is too many requests too', () async {
      final error = await answered(ResponseBody.fromString('Too Many Requests', 429));

      expect(error.kind, ApiErrorKind.tooManyRequests);
    });

    test('a body without an error key is a server error with no message', () async {
      final error = await answered(_json('{"detail":"x"}', 500));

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
        _json('{"error":{"code":"4001","message":"Plan expired"}}', 400),
      );

      expect(error.kind, ApiErrorKind.server);
      expect(error.serverMessage, 'Plan expired');
      expect(error.code, 4001);
      expect(error.errorCode, '4001');
    });

    test('a server message that is not text is ignored', () async {
      final error = await answered(_json('{"error":{"message":42}}', 400));

      expect(error.serverMessage, isNull);
    });

    test('a blank server message is ignored', () async {
      final error = await answered(_json('{"error":{"code":"4001","message":" "}}', 400));

      expect(error.serverMessage, isNull);
    });
  });
}
