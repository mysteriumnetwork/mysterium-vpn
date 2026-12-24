import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
import 'package:mysterium_vpn/common/utils/resolve_error_msg.dart';
import 'package:mysterium_vpn/generated/l10n.dart';

void main() {
  final options = RequestOptions(path: '/x');

  ApiException failed(ApiErrorKind kind, {String? serverMessage}) => ApiException(
    options,
    'Request failed',
    code: 500,
    kind: kind,
    serverMessage: serverMessage,
    identifier: 'x',
    endpoint: '/x',
    severity: ExceptionSeverity.high,
  );

  group('resolveErrorMessage', () {
    test('describes each kind of API failure', () {
      expect(resolveErrorMessage(failed(ApiErrorKind.offline)), S.current.tunnelNoNetwork);
      expect(
        resolveErrorMessage(failed(ApiErrorKind.unreachable)),
        S.current.serverUnreachableError,
      );
      expect(
        resolveErrorMessage(failed(ApiErrorKind.unavailable)),
        S.current.serviceUnavailableError,
      );
      expect(
        resolveErrorMessage(failed(ApiErrorKind.tooManyRequests)),
        S.current.toManyRequestsErrorMsg,
      );
      expect(resolveErrorMessage(failed(ApiErrorKind.server)), S.current.somethingWentWrong);
    });

    test("shows the server's own message, never the log text", () {
      final error = failed(ApiErrorKind.server, serverMessage: 'Plan expired');

      expect(resolveErrorMessage(error), 'Plan expired');
    });

    test('falls back for other errors', () {
      expect(
        resolveErrorMessage(DioException(requestOptions: options)),
        S.current.somethingWentWrong,
      );
      expect(resolveErrorMessage('Plain text'), 'Plain text');
      expect(resolveErrorMessage(Object()), S.current.somethingWentWrong);
      expect(resolveErrorMessage(null), S.current.somethingWentWrong);
    });
  });
}
