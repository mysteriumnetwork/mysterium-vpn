import 'package:dio/dio.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
import 'package:mysterium_vpn/stores/stores.dart';

const _kLoggedKey = 'api_failure_logged';

/// Logs `api_request_failed` once per request that failed for good.
///
/// After ApiErrorsInterceptor: an error passes it once per retry level and again
/// after a 401 replay, all carrying the options it marks. Offline is not a failure.
class ApiFailureEventInterceptor extends Interceptor {
  ApiFailureEventInterceptor(this._analytics);

  final AnalyticsStore Function() _analytics;

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final options = err.requestOptions;
    if (err is ApiException &&
        err.kind != ApiErrorKind.offline &&
        options.extra[_kLoggedKey] != true) {
      options.extra[_kLoggedKey] = true;
      _analytics()
          .logEvent(
            AnalyticsEvent.apiRequestFailed,
            parameters: {
              'message': err.message,
              'status_code': err.code,
              'error_code': ?err.errorCode,
              'endpoint': err.endpoint,
              'method': options.method,
              'error_type': 'api_exception',
            },
          )
          .ignore();
    }
    handler.next(err);
  }
}
