import 'package:flutter/widgets.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
import 'package:mysterium_vpn/common/extensions/vpn_location.dart';
import 'package:mysterium_vpn/common/utils/resolve_error_msg.dart';
import 'package:mysterium_vpn/generated/l10n.dart';
import 'package:mysterium_vpn/stores/vpn_error.dart';

/// Maps a translation-free [VpnError] from the store to a localized message.
/// Lives in the view layer so `VpnStore` stays free of translation.
String vpnErrorMessage(BuildContext context, VpnError error) => switch (error.type) {
  VpnErrorType.connectionTimeout => S.current.connectionTimeout,
  VpnErrorType.failedToConnect => S.current.failedToConnectError(error.errorCode ?? 0),
  VpnErrorType.tunnelSetupFailed => S.current.tunnelSetupError,
  VpnErrorType.tunnelPermissionRequired => S.current.tunnelPermissionRequired,
  VpnErrorType.favoriteIpUnavailable => S.current.favoriteIpUnavailableError,
  VpnErrorType.locationUnavailable => S.current.locationUnavailableTitle(
    error.location?.getName(context) ?? '',
  ),
  VpnErrorType.apiError => switch (error.apiError) {
    // A server error keeps its code, which support asks for.
    ApiException(kind: ApiErrorKind.server, :final code) => S.current.failedToConnectError(code),
    final api => resolveErrorMessage(api),
  },
};
