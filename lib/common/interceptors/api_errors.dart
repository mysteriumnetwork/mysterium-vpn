import 'package:dio/dio.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';

class ApiErrorsInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    // Already mapped upstream; re-wrapping would lose its code and severity.
    if (err is ApiException) {
      return handler.next(err);
    }

    final endpoint = err.requestOptions.path;
    final body = switch (err.response?.data) {
      final Map<String, dynamic> data => data,
      _ => null,
    };
    final errorBodyCode = switch (body?['error']) {
      {'code': final Object code} => code.toString(),
      _ => null,
    };
    final code = int.tryParse(errorBodyCode ?? '') ?? err.response?.statusCode ?? 500;
    final kind = switch (code) {
      4029 || 429 => ApiErrorKind.tooManyRequests,
      503 => ApiErrorKind.unavailable,
      _ when body?['status'] == 503 => ApiErrorKind.unavailable,
      _ => ApiErrorKind.server,
    };
    final serverMessage = switch (body?['error']) {
      {'message': final String message} when message.trim().isNotEmpty => message,
      _ => null,
    };

    return handler.next(
      ApiException(
        err.requestOptions,
        serverMessage ?? 'Request failed',
        code: code,
        kind: kind,
        serverMessage: serverMessage,
        identifier: 'Dio Exception ${err.message} \nat  $endpoint',
        endpoint: endpoint,
        severity: body == null || code >= 500 ? ExceptionSeverity.high : ExceptionSeverity.medium,
        errorCode: errorBodyCode,
        // Lets callers tell a rejection from a transport failure.
        response: err.response,
      ),
    );
  }
}
