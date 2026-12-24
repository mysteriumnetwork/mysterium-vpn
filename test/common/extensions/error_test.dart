import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
import 'package:mysterium_vpn/common/extensions/extensions.dart';

void main() {
  final options = RequestOptions(path: '/connect');

  ApiException mapped(int code, {int? status, ApiErrorKind kind = ApiErrorKind.server}) =>
      ApiException(
        options,
        'failed',
        code: code,
        kind: kind,
        identifier: 'failed',
        endpoint: '/connect',
        severity: ExceptionSeverity.low,
        response: status == null
            ? null
            : Response<dynamic>(requestOptions: options, statusCode: status),
      );

  group('DioException.gotNoAnswer', () {
    test('holds for a transport failure the interceptors mapped', () {
      expect(mapped(1, kind: ApiErrorKind.unreachable).gotNoAnswer, isTrue);
    });

    test('holds for a failure nothing mapped', () {
      expect(DioException(requestOptions: options).gotNoAnswer, isTrue);
    });

    test('does not hold for a rejection', () {
      expect(mapped(403, status: 403).gotNoAnswer, isFalse);
    });

    test('does not hold for a request stopped before dispatch', () {
      expect(mapped(0, kind: ApiErrorKind.offline).gotNoAnswer, isFalse);
    });
  });
}
