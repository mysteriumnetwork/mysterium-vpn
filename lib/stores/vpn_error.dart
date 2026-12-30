import 'dart:async';

import 'package:flutter/services.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
import 'package:mysterium_vpn/models/models.dart';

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
  favoriteIpUnavailable,
  locationUnavailable,
}

/// Not const: an equal instance would not notify, so a repeated error would go unseen.
class VpnError {
  VpnError(this.type, {this.errorCode, this.apiError, this.location});

  final VpnErrorType type;

  /// Present for [VpnErrorType.failedToConnect].
  final int? errorCode;

  /// Present for [VpnErrorType.apiError].
  final ApiException? apiError;

  /// Present for [VpnErrorType.locationUnavailable].
  final VPNLocation? location;
}

/// What a failed connect logs and shows; `error` is null when it is shown elsewhere.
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
      TimeoutException() => VpnError(VpnErrorType.connectionTimeout),
      UnavailableLocationException(reason: UnavailableReason.favoriteIp) => VpnError(
        VpnErrorType.favoriteIpUnavailable,
      ),
      UnavailableLocationException() ||
      DeviceLimitReachedException() ||
      TunnelCheckFailedException() => null,
      final ApiException api => VpnError(VpnErrorType.apiError, apiError: api),
      _ => VpnError(VpnErrorType.failedToConnect, errorCode: code),
    },
  );
}

/// Classifies a failed tunnel setup as needing the user's permission or as any other failure.
VpnErrorType tunnelSetupErrorOf(Object e) => switch (e) {
  PlatformException(:final message?)
      when message.contains('Permissions are not given') || message.contains('permission denied') =>
    VpnErrorType.tunnelPermissionRequired,
  _ => VpnErrorType.tunnelSetupFailed,
};
