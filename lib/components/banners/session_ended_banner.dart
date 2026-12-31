import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/ui/ui.dart';
import 'package:mysterium_vpn/generated/l10n.dart';
import 'package:mysterium_vpn/providers/service_providers.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';

class SessionEndedBanner extends ConsumerWidget {
  const SessionEndedBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vpnStore = ref.watch(vpnStorePOD);
    final logger = ref.watch(loggerPOD);

    Future<void> handleReconnect() async {
      try {
        await vpnStore.reconnectSession(source: ConnectSource.banner);
      } catch (e, stackTrace) {
        logger.warning('Reconnect after an ended session failed: $e', e, stackTrace);
        showSnackbar(S.current.somethingWentWrong);
      }
    }

    return AlertModal(
      type: AlertModalType.error,
      title: S.current.tooManyConnectionsBannerTitle,
      primaryButton: ButtonSecondary(
        size: ButtonSize.small,
        onPressed: handleReconnect,
        child: Text(S.current.tooManyConnectionsBannerCTAReconnect),
      ),
    );
  }
}
