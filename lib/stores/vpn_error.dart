import 'dart:async';

import 'package:mysterium_vpn/common/exceptions/exceptions.dart';

/// A user-facing VPN connection failure surfaced by `VpnStore`.
///
/// The store sets this (translation-free); the UI layer maps it to a localized
/// message and shows it — see `vpnErrorMessage` + the reaction in
/// `useHomeAutorun`.
enum VpnErrorType {
  connectionTimeout,
  failedToConnect,
  tunnelSetupFailed,
  tunnelPermissionRequired,
  apiError,
}

class VpnError {
  const VpnError(this.type, {this.errorCode, this.apiError});

  final VpnErrorType type;

  /// Present for [VpnErrorType.failedToConnect].
  final int? errorCode;

  /// Present for [VpnErrorType.apiError].
  final ApiException? apiError;
}

/// What a failed connect logs and shows; `error` is null when it has its own UI.
typedef ConnectFailure = ({int code, String label, String detail, VpnError? error});

ConnectFailure connectFailureOf(Object e) {
  final code = switch (e) {
    VpnConnectException(:final code) => code,
    ApiException(:final code) => code,
    TimeoutException() => 1112,
    _ => 1113,
  };
  return (
    code: code,
    label: switch (e) {
      TimeoutException() => 'connectionTimeout',
      UnavailableLocationException() => 'locationUnavailable',
      DeviceLimitReachedException() => 'deviceLimitReached',
      ApiException(kind: ApiErrorKind.tooManyRequests) => 'tooManyRequests',
      _ => 'failedToConnect($code)',
    },
    detail: e is TimeoutException ? e.message ?? e.toString() : e.toString(),
    error: switch (e) {
      TimeoutException() => const VpnError(VpnErrorType.connectionTimeout),
      UnavailableLocationException() || DeviceLimitReachedException() => null,
      final ApiException api => VpnError(VpnErrorType.apiError, apiError: api),
      _ => VpnError(VpnErrorType.failedToConnect, errorCode: code),
    },
  );
}
