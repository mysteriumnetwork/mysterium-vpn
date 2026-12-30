import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/ui/keys.dart';
import 'package:mysterium_vpn/generated/l10n.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';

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
    if (!store.isProtocolSupported) {
      return S.current.splitTunnelingNotWithOpenVpn;
    }
    // The picks do not describe the running tunnel yet.
    if (connected && store.needsReconnect) {
      return S.current.splitTunnelingReconnect;
    }
    final count = store.enabled ? store.selectedInstalled.length : 0;
    return count == 0 ? S.current.splitTunnelingDesc : S.current.splitTunnelingAppsCount(count);
  }
}
