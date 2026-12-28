import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';

class ConnectionErrorsInterceptor extends Interceptor {
  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final connectivityStatus = await Connectivity().checkConnectivity();
    if (!connectivityStatus.hasConnectivity) {
      final endpoint = options.path;
      return handler.reject(
        ApiException(
          options,
          'No internet connection',
          code: 0,
          kind: ApiErrorKind.offline,
          identifier: 'No internet connection \nat  $endpoint',
          endpoint: endpoint,
          severity: ExceptionSeverity.low,
        ),
      );
    }

    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.type == DioExceptionType.connectionError) {
      return handler.next(serverUnreachable(err));
    }

    handler.next(err);
  }
}

/// No answer from the server, whatever the transport saw.
ApiException serverUnreachable(DioException err) {
  final endpoint = err.requestOptions.path;
  return ApiException(
    err.requestOptions,
    'Server unreachable',
    code: 1,
    kind: ApiErrorKind.unreachable,
    identifier: '${err.type.name} ${err.message} \nat  $endpoint',
    endpoint: endpoint,
    severity: ExceptionSeverity.low,
  );
}
