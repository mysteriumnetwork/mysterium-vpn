import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mysterium_vpn/common/interceptors/refresh_token.dart';
import 'package:mysterium_vpn/common/interceptors/retry_request.dart';
import 'package:talker/talker.dart';

/// Answers 401 for the first [refusals] requests, then 200, and keeps what it was asked.
class _ExpiredOnceAdapter implements HttpClientAdapter {
  int refusals = 1;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      '{}',
      requests.length <= refusals ? 401 : 200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late Dio dio;
  late _ExpiredOnceAdapter adapter;
  late Talker talker;

  setUp(() {
    adapter = _ExpiredOnceAdapter();
    talker = Talker(settings: TalkerSettings(useConsoleLogs: false));
    dio = Dio(BaseOptions(baseUrl: 'https://api.test'))..httpClientAdapter = adapter;
    dio.interceptors.add(RefreshTokenInterceptor(dio: dio, logger: talker));
    refreshTokenCallback = () async {};
  });

  tearDown(() => refreshTokenCallback = null);

  test('replays the request once the token is refreshed', () async {
    final response = await dio.get<dynamic>('/subscription');

    expect(response.statusCode, 200);
    expect(adapter.requests, hasLength(2));
  });

  test('a replay that is refused too is handed back instead of refreshed again', () async {
    // Finite so a regression fails the count instead of hanging the suite.
    adapter.refusals = 10;
    var refreshes = 0;
    refreshTokenCallback = () async => refreshes++;

    await expectLater(
      dio.get<dynamic>('/subscription'),
      throwsA(isA<DioException>().having((e) => e.response?.statusCode, 'status', 401)),
    );

    expect(refreshes, 1);
    expect(adapter.requests, hasLength(2));
  });

  test("the replay is still the caller's request", () async {
    // A replay that dropped these would outlive a cancel and be retried.
    final token = CancelToken();

    await dio.get<dynamic>(
      '/connection/disconnect',
      cancelToken: token,
      options: Options(extra: kNoRetryExtra),
    );

    expect(adapter.requests[1].cancelToken, same(token));
    expect(adapter.requests[1].disableRetry, isTrue);
  });

  test('a request cancelled while the token was refreshing is not replayed', () async {
    final token = CancelToken();
    refreshTokenCallback = () async => token.cancel();

    await expectLater(
      dio.get<dynamic>('/connection/disconnect', cancelToken: token),
      throwsA(isA<DioException>().having((e) => e.type, 'type', DioExceptionType.cancel)),
    );
    await pumpEventQueue();

    expect(adapter.requests, hasLength(1));
  });

  group('an ended session is a warning, not an error report', () {
    List<LogLevel?> levels() => talker.history.map((e) => e.logLevel).toList();

    test('the refresh request itself refused', () async {
      await expectLater(
        dio.post<dynamic>('/token', data: {'grant_type': 'refresh_token'}),
        throwsA(isA<DioException>()),
      );

      expect(levels(), [LogLevel.warning]);
    });

    test('the refresh failing', () async {
      refreshTokenCallback = () async => throw Exception('session rejected');

      await expectLater(dio.get<dynamic>('/subscription'), throwsA(isA<DioException>()));

      expect(levels(), [LogLevel.warning]);
    });
  });
}
