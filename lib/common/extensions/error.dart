import 'package:dio/dio.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';

extension DioExceptionAnswer on DioException {
  /// No answer: not a rejection, and not offline, which is stopped before dispatch.
  bool get gotNoAnswer {
    final error = this;
    return error.response == null && !(error is ApiException && error.kind == ApiErrorKind.offline);
  }
}
