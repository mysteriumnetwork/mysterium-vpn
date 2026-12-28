import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/interceptors/api_errors.dart';
import 'package:mysterium_vpn/common/interceptors/api_failure_event.dart';
import 'package:mysterium_vpn/common/interceptors/connection_errors.dart';
import 'package:mysterium_vpn/common/interceptors/refresh_token.dart';
import 'package:mysterium_vpn/common/interceptors/retry_request.dart';
import 'package:mysterium_vpn/common/interceptors/transport_errors.dart';
import 'package:talker/talker.dart';

import '../../support/fake_connectivity.dart';
import '../../support/mocks.dart';
import '../../support/stub_http_adapter.dart';

void main() {
  late MockAnalyticsStore analytics;

  setUp(() {
    installFakeConnectivity();
    analytics = MockAnalyticsStore();
    refreshTokenCallback = () async {};
  });

  tearDown(() => refreshTokenCallback = null);

  /// The order `vpnApiDioPOD` uses, without the delays between retries.
  Dio dioWith(StubHttpAdapter adapter) {
    final dio = Dio()..httpClientAdapter = adapter;
    final talker = Talker(settings: TalkerSettings(useConsoleLogs: false));
    return dio
      ..interceptors.addAll([
        RefreshTokenInterceptor(dio: dio, logger: talker),
        TransportErrorsInterceptor(),
        RetryRequestInterceptor(dio: dio, retryDelays: const []),
        ConnectionErrorsInterceptor(),
        ApiErrorsInterceptor(),
        ApiFailureEventInterceptor(() => analytics),
      ]);
  }

  Future<void> fail(Dio dio, {CancelToken? cancelToken}) => expectLater(
    dio.get<void>('/subscription', cancelToken: cancelToken),
    throwsA(isA<DioException>()),
  );

  List<Map<String, dynamic>?> events() => verify(
    analytics.logEvent(AnalyticsEvent.apiRequestFailed, parameters: captureAnyNamed('parameters')),
  ).captured.cast<Map<String, dynamic>?>();

  test('a failed request logs one event with what failed', () async {
    final adapter = StubHttpAdapter(
      (_) async => jsonResponse('{"error":{"code":"4001","message":"Plan expired"}}', 400),
    );

    await fail(dioWith(adapter));

    expect(events(), [
      {
        'message': 'Plan expired',
        'status_code': 4001,
        'error_code': '4001',
        'endpoint': '/subscription',
        'method': 'GET',
        'error_type': 'api_exception',
      },
    ]);
  });

  test('a request retried before it fails logs one event', () async {
    final adapter = StubHttpAdapter(
      (o) => throw DioException.connectionError(requestOptions: o, reason: 'refused'),
    );

    await fail(dioWith(adapter));

    expect(adapter.requests, 4);
    expect(events().single?['status_code'], 1);
  });

  test('a 401 whose replay is refused too logs one event', () async {
    final adapter = StubHttpAdapter((_) async => jsonResponse('{}', 401));

    await fail(dioWith(adapter));

    expect(adapter.requests, 2);
    expect(events(), hasLength(1));
  });

  test('a cancelled request logs nothing', () async {
    final token = CancelToken();
    final adapter = StubHttpAdapter((o) async {
      token.cancel();
      throw DioException.requestCancelled(requestOptions: o, reason: 'left the screen');
    });

    await fail(dioWith(adapter), cancelToken: token);
    // dio hands the caller the cancel first and runs the rest of the chain after.
    await pumpEventQueue();

    verifyNever(analytics.logEvent(any, parameters: anyNamed('parameters')));
  });

  test('a retry stopped for having no network logs nothing', () async {
    final adapter = StubHttpAdapter((o) {
      installFakeConnectivity(results: const [ConnectivityResult.none]);
      throw DioException.connectionError(requestOptions: o, reason: 'refused');
    });

    await fail(dioWith(adapter));
    await pumpEventQueue();

    expect(adapter.requests, 1);
    verifyNever(analytics.logEvent(any, parameters: anyNamed('parameters')));
  });
}
