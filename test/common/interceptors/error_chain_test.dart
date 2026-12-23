import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
import 'package:mysterium_vpn/common/interceptors/api_errors.dart';
import 'package:mysterium_vpn/common/interceptors/connection_errors.dart';
import 'package:mysterium_vpn/generated/l10n.dart';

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

  group('ApiErrorsInterceptor messages', () {
    test('a 503 shows the localized message, not the HTTP client text', () async {
      final adapter = _StubAdapter((_) async => _json('{"status":503}', 503));
      final error = await failure(dioWith([ApiErrorsInterceptor()], adapter));

      expect(error.message, S.current.serviceUnavailableError);
    });

    test('a body without an error key shows the generic message', () async {
      final adapter = _StubAdapter((_) async => _json('{"detail":"x"}', 500));
      final error = await failure(dioWith([ApiErrorsInterceptor()], adapter));

      expect(error.message, S.current.somethingWentWrong);
    });

    test('a non-JSON failure shows the generic message', () async {
      final adapter = _StubAdapter((_) async => ResponseBody.fromString('Bad Gateway', 502));
      final error = await failure(dioWith([ApiErrorsInterceptor()], adapter));

      expect(error.message, S.current.somethingWentWrong);
    });

    test('a server-provided message is kept', () async {
      final adapter = _StubAdapter(
        (_) async => _json('{"error":{"code":"4001","message":"Plan expired"}}', 400),
      );
      final error = await failure(dioWith([ApiErrorsInterceptor()], adapter));

      expect(error.message, 'Plan expired');
      expect(error.code, 4001);
    });
  });
}
