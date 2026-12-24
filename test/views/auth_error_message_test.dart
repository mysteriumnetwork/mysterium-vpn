import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
import 'package:mysterium_vpn/generated/l10n.dart';
import 'package:mysterium_vpn/stores/auth/auth_error.dart';
import 'package:mysterium_vpn/views/auth_error_message.dart';

void main() {
  test('describes a failed request as resolveErrorMessage does', () {
    final error = AuthError(
      AuthErrorType.apiError,
      ApiException(
        RequestOptions(),
        'Request failed',
        code: 4029,
        kind: ApiErrorKind.tooManyRequests,
        identifier: 'x',
        endpoint: '/x',
        severity: ExceptionSeverity.medium,
      ),
    );

    expect(authErrorMessage(error), S.current.toManyRequestsErrorMsg);
  });

  test('falls back without a request', () {
    expect(authErrorMessage(const AuthError(AuthErrorType.apiError)), S.current.somethingWentWrong);
  });
}
