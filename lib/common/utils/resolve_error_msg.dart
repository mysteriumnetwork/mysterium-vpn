import 'package:dio/dio.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
import 'package:mysterium_vpn/generated/l10n.dart';

String resolveErrorMessage(Object? error) => switch (error) {
  ApiException(:final kind, :final serverMessage) => switch (kind) {
    ApiErrorKind.offline => S.current.tunnelNoNetwork,
    ApiErrorKind.unreachable => S.current.serverUnreachableError,
    ApiErrorKind.unavailable => S.current.serviceUnavailableError,
    ApiErrorKind.tooManyRequests => S.current.toManyRequestsErrorMsg,
    ApiErrorKind.server => serverMessage ?? S.current.somethingWentWrong,
  },
  DioException(:final message) => message ?? S.current.somethingWentWrong,
  Exception() => error.toString(),
  final String message => message,
  _ => S.current.somethingWentWrong,
};
