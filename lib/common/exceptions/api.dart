import 'package:dio/dio.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';

/// What a failed request means for the user; the view picks the words.
enum ApiErrorKind { offline, unreachable, tooManyRequests, unavailable, server }

class ApiException extends DioException {
  ApiException(
    RequestOptions requestOptions,
    String message, {
    required this.code,
    required this.kind,
    required this.identifier,
    required this.endpoint,
    required this.severity,
    this.serverMessage,
    this.errorCode,
    this.reason,
    super.response,
  }) : super(requestOptions: requestOptions, message: message);

  /// For logs; `resolveErrorMessage` gives the user-facing text.
  @override
  String get message => super.message!;
  String identifier;
  final int code;
  final String endpoint;
  final ExceptionSeverity severity;
  final ApiErrorKind kind;

  /// The backend's own explanation, shown as is.
  final String? serverMessage;
  final String? errorCode;

  /// Tells apart the cases that share a [code].
  final String? reason;

  @override
  String toString() => '$message [code: $code]';
}
