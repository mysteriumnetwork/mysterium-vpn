import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
import 'package:mysterium_vpn/generated/l10n.dart';
import 'package:mysterium_vpn/stores/vpn_error.dart';
import 'package:mysterium_vpn/views/vpn_error_message.dart';

VpnError _failed(int code, ApiErrorKind kind) => VpnError(
  VpnErrorType.apiError,
  apiError: ApiException(
    RequestOptions(),
    'Request failed',
    code: code,
    kind: kind,
    identifier: 'x',
    endpoint: '/x',
    severity: ExceptionSeverity.medium,
  ),
);

void main() {
  test('describes a failed request as resolveErrorMessage does', () {
    expect(vpnErrorMessage(_failed(0, ApiErrorKind.offline)), S.current.tunnelNoNetwork);
  });

  test('a rate limit shows the too-many-requests message', () {
    expect(
      vpnErrorMessage(_failed(4029, ApiErrorKind.tooManyRequests)),
      S.current.toManyRequestsErrorMsg,
    );
  });

  test('a server error shows its code', () {
    expect(vpnErrorMessage(_failed(500, ApiErrorKind.server)), S.current.failedToConnectError(500));
  });

  test('an unavailable favorite IP says so', () {
    expect(
      vpnErrorMessage(VpnError(VpnErrorType.favoriteIpUnavailable)),
      S.current.favoriteIpUnavailableError,
    );
  });

  test('a refused split points to its settings', () {
    expect(
      vpnErrorMessage(VpnError(VpnErrorType.splitTunnelRefused)),
      S.current.splitTunnelingConnectError,
    );
  });

  test('a request failure without its exception falls back to the generic message', () {
    expect(vpnErrorMessage(VpnError(VpnErrorType.apiError)), S.current.somethingWentWrong);
  });
}
