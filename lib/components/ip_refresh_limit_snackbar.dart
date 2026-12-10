import 'package:flutter/material.dart';
import 'package:mysterium_vpn/common/extensions/extensions.dart';
import 'package:mysterium_vpn/common/utils/utils.dart';
import 'package:mysterium_vpn/components/ip_refresh_cooldown_builder.dart';
import 'package:mysterium_vpn/generated/l10n.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';

/// Refresh-limit snackbar; its time keeps counting down while it is on screen.
class IpRefreshLimitSnackbar extends StatelessWidget {
  const IpRefreshLimitSnackbar({required this.store, super.key});

  final IpRefreshCooldownStore store;

  @override
  Widget build(BuildContext context) => IpRefreshCooldownBuilder(
    store: store,
    builder: (context, remaining) => Snackbar.rich(
      messageSpan: placeholderSpan(
        S.current.ipRefreshLimitReached,
        remaining.toMinutesSeconds(),
        style: TextStyle(
          fontWeight: Theme.of(context).textStyles.textSm.semibold.fontWeight,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      type: SnackbarType.warning,
      icon: UntitledUI.clock_stopwatch,
    ),
  );
}
