import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/ui/keys.dart';
import 'package:mysterium_vpn/generated/l10n.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';

/// Why this system or the selected protocol cannot do it; null if they can.
String? splitTunnelLock(SplitTunnelStore store) => switch (store) {
  SplitTunnelStore(isProtocolSupported: true) => null,
  SplitTunnelStore(platform: SplitTunnelPlatform.oldWindows) => S.current.splitTunnelingOldWindows,
  SplitTunnelStore(protocol: ProtocolType.openvpn) => S.current.splitTunnelingNotWithOpenVpn,
  _ => S.current.notAvailableMsg,
};

/// Opens the split tunneling page from the connection settings.
class SplitTunnelCard extends ConsumerWidget {
  const SplitTunnelCard({required this.position, super.key});

  final SettingsCardPosition position;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(splitTunnelStorePOD);
    final tabsStore = ref.watch(homeTabsStorePOD);
    final authSessionStore = ref.watch(authSessionStorePOD);
    final vpnStore = ref.watch(vpnStorePOD);

    return Observer(
      builder: (_) => SettingsCard(
        key: K.splitTunnelCard,
        title: S.current.splitTunneling,
        subtitle: _subtitle(store, connected: vpnStore.isConnected),
        position: position,
        onTap: authSessionStore.isAuthenticated && store.isProtocolSupported
            ? () => tabsStore.openSettingsSubPage(SettingCategory.splitTunneling)
            : null,
        trailing: store.isProtocolSupported
            ? Icon(
                UntitledUI.chevron_right,
                size: 24,
                color: Theme.of(context).palette.iconTertiary,
              )
            : null,
      ),
    );
  }

  static String _subtitle(SplitTunnelStore store, {required bool connected}) {
    if (splitTunnelLock(store) case final reason?) {
      return reason;
    }
    // The picks do not describe the running tunnel yet.
    if (connected && store.needsReconnect) {
      return S.current.splitTunnelingReconnect;
    }
    final count = store.enabled ? store.selectedInstalled.length : 0;
    if (count == 0) {
      return store.hasModes ? S.current.splitTunnelingModesDesc : S.current.splitTunnelingDesc;
    }
    return switch (store.mode) {
      SplitTunnelMode.exclude => S.current.splitTunnelingAppsCount(count),
      SplitTunnelMode.include => S.current.splitTunnelingIncludeCount(count),
    };
  }
}
