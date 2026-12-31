import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/stores/vpn_error.dart';

const _france = VPNLocation(
  id: 'fr',
  ipType: IPType.datacenter,
  translations: {},
  countryCode: 'fr',
);

ApiException _api(int code, ApiErrorKind kind) => ApiException(
  RequestOptions(path: '/connect'),
  'Request failed',
  code: code,
  kind: kind,
  identifier: 'id',
  endpoint: '/connect',
  severity: ExceptionSeverity.medium,
);

void main() {
  void expectFailure(
    Object error, {
    required int code,
    required String label,
    required VpnErrorType? type,
    String? detail,
  }) {
    final failure = connectFailureOf(error);
    expect(failure.code, code, reason: 'code');
    expect(failure.label, label, reason: 'label');
    expect(failure.detail, detail ?? error.toString(), reason: 'detail');
    expect(failure.error?.type, type, reason: 'error type');
    expect(
      failure.error?.errorCode,
      type == VpnErrorType.failedToConnect ? code : null,
      reason: 'error code',
    );
    expect(
      failure.error?.apiError,
      type == VpnErrorType.apiError ? same(error) : isNull,
      reason: 'api error',
    );
  }

  test('a timeout keeps its own message and shows the timeout error', () {
    expectFailure(
      TimeoutException('connect timed out'),
      code: 1112,
      label: 'connectionTimeout',
      detail: 'connect timed out',
      type: VpnErrorType.connectionTimeout,
    );
  });

  test('a timeout without a message falls back to its text', () {
    expectFailure(
      TimeoutException(null),
      code: 1112,
      label: 'connectionTimeout',
      type: VpnErrorType.connectionTimeout,
    );
  });

  test('an unavailable location shows no error of its own', () {
    expectFailure(
      const UnavailableLocationException(_france),
      code: 1113,
      label: 'locationUnavailable',
      type: null,
    );
  });

  test('an unavailable city shows no error of its own', () {
    expectFailure(
      const UnavailableLocationException(_france, reason: UnavailableReason.city),
      code: 1113,
      label: 'locationUnavailable',
      type: null,
    );
  });

  test('an unavailable favorite IP shows its own error and logs as an unavailable location', () {
    expectFailure(
      const UnavailableLocationException(_france, reason: UnavailableReason.favoriteIp),
      code: 1113,
      label: 'locationUnavailable',
      type: VpnErrorType.favoriteIpUnavailable,
      detail: const UnavailableLocationException(_france).toString(),
    );
  });

  test('the device limit shows no error, as its dialog does', () {
    expectFailure(
      const DeviceLimitReachedException(),
      code: 1113,
      label: 'deviceLimitReached',
      type: null,
    );
  });

  test('a failed tunnel check has already shown its error', () {
    expectFailure(
      const TunnelCheckFailedException(),
      code: 1113,
      label: 'failedToConnect(1113)',
      type: null,
    );
  });

  test('a rate limit carries the request failure', () {
    expectFailure(
      _api(4029, ApiErrorKind.tooManyRequests),
      code: 4029,
      label: 'tooManyRequests',
      type: VpnErrorType.apiError,
    );
  });

  for (final (code, kind) in [
    (0, ApiErrorKind.offline),
    (1, ApiErrorKind.unreachable),
    (503, ApiErrorKind.unavailable),
    (500, ApiErrorKind.server),
  ]) {
    test('a ${kind.name} request failure carries itself for the view to describe', () {
      expectFailure(
        _api(code, kind),
        code: code,
        label: 'failedToConnect($code)',
        type: VpnErrorType.apiError,
      );
    });
  }

  test('a tunnel that fails to start shows its code', () {
    expectFailure(
      VpnConnectException('WireGuard failed to start'),
      code: 1111,
      label: 'failedToConnect(1111)',
      type: VpnErrorType.failedToConnect,
    );
  });

  test('anything else shows the generic code', () {
    expectFailure(
      Exception('boom'),
      code: 1113,
      label: 'failedToConnect(1113)',
      type: VpnErrorType.failedToConnect,
    );
  });

  group('tunnelSetupErrorOf', () {
    for (final message in ['Permissions are not given', 'VPN permission denied by user']) {
      test('"$message" needs the user\'s permission', () {
        expect(
          tunnelSetupErrorOf(PlatformException(code: 'error', message: message)),
          VpnErrorType.tunnelPermissionRequired,
        );
      });
    }

    for (final (name, error) in [
      ('another platform failure', PlatformException(code: 'error', message: 'adapter busy')),
      ('a platform failure without a message', PlatformException(code: 'error')),
      ('a non-platform failure', Exception('Permissions are not given')),
    ]) {
      test('$name is a setup failure', () {
        expect(tunnelSetupErrorOf(error), VpnErrorType.tunnelSetupFailed);
      });
    }
  });
}
