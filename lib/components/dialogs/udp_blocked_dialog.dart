import 'package:flutter/material.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/components/dialogs/confirmation_dialog.dart';
import 'package:mysterium_vpn/generated/l10n.dart';

/// Offers a move to [protocol] after UDP was found blocked on the current
/// network. Resolves true when the user accepts the switch.
Future<bool> showUdpBlockedDialog(BuildContext context, {required ProtocolType protocol}) async {
  var switched = false;
  await shownConfirmationDialog(
    context,
    title: S.current.udpBlockedTitle,
    supportingText: S.current.udpBlockedFallbackDesc(protocol.label),
    confirmText: S.current.udpBlockedFallbackConfirm(protocol.label),
    cancelText: S.current.notNowBtn,
    onConfirm: () => switched = true,
  );
  return switched;
}
