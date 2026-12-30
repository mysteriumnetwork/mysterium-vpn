import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mobx/mobx.dart';
import 'package:mysterium_vpn/common/constants/constants.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/hooks/hooks.dart';
import 'package:mysterium_vpn/common/ui/ui.dart';
import 'package:mysterium_vpn/components/components.dart';
import 'package:mysterium_vpn/generated/l10n.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:mysterium_vpn/views/settings/blocker_picker.dart';
import 'package:mysterium_vpn/views/settings/protocol_picker.dart';
import 'package:mysterium_vpn/views/settings/settings_action_button.dart';
import 'package:mysterium_vpn/views/settings/split_tunnel_card.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';

class ConnectionSettings extends HookConsumerWidget {
  const ConnectionSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vpnStore = ref.watch(vpnStorePOD);
    final refreshIPStore = ref.read(refreshIPStorePOD);
    final analyticsStore = ref.read(analyticsStorePOD);
    final remoteConfigStore = ref.read(remoteConfigStorePOD);
    final handleToggleConnection = useHandleToggleConnection();
    final dnsStore = ref.watch(dnsStorePOD);
    final authSessionStore = ref.watch(authSessionStorePOD);
    final vpnProtocolStore = ref.watch(vpnProtocolStorePOD);
    final splitTunnelStore = ref.watch(splitTunnelStorePOD);
    final isDesktop = ScreenType.of(context) >= ScreenType.tablet;
    final theme = Theme.of(context);

    return Observer(
      builder: (_) {
        final disableSettings = !authSessionStore.isAuthenticated;

        final showReset = !remoteConfigStore.hideResetAppSetting && !Platform.isAndroid;
        final showBlocker =
            !dnsStore.hideMalwareContentBlocker || !dnsStore.hideNotSafeContentBlocker;
        final showProtocol = vpnProtocolStore.isProtocolPickerAvailable;
        // Without the remote flag too, while the running tunnel still leaves apps out.
        final showSplitTunnel =
            splitTunnelStore.isAvailable ||
            (splitTunnelStore.isProtocolSupported &&
                splitTunnelStore.needsReconnect &&
                vpnStore.isConnected);

        final builders = <Widget Function(SettingsCardPosition)>[];
        if (showReset) {
          builders.add(
            (pos) => SettingsCard(
              title: S.current.resetAppTitle,
              subtitle: S.current.resetAppDesc,
              position: pos,
              trailing: SettingsActionButton(
                onPressed:
                    vpnStore.resetAppFuture?.status == FutureStatus.pending || disableSettings
                    ? null
                    : () => _onConfirmResetApp(
                        context: context,
                        analyticsStore: analyticsStore,
                        vpnStore: vpnStore,
                        handleToggleConnection: handleToggleConnection,
                      ),
                child: Text(S.current.resetBtn),
              ),
            ),
          );
        }

        builders.add(
          (pos) => SettingsCard(
            title: S.current.changeIpOnReconnect,
            subtitle: S.current.changeIpOnReconnectDesc,
            position: pos,
            trailing: Observer(
              builder: (context) => refreshIPStore.refreshIPFuture.status == FutureStatus.pending
                  ? const LoadingIndicator()
                  : Switch(
                      value: refreshIPStore.refreshIPConnection,
                      onChanged: disableSettings
                          ? null
                          : (val) async {
                              HapticLevel.selection.fire();
                              await refreshIPStore.toggleRefreshIPWhenConnecting();
                              analyticsStore.logEvent(
                                val
                                    ? AnalyticsEvent.refreshIpEnable
                                    : AnalyticsEvent.refreshIpDisable,
                              );
                            },
                    ),
            ),
          ),
        );

        if (showBlocker) {
          builders.add((pos) => BlockerPicker(position: pos));
        }

        if (showProtocol) {
          builders.add((pos) => ProtocolPicker(position: pos));
        }

        if (showSplitTunnel) {
          builders.add((pos) => SplitTunnelCard(position: pos));
        }

        // DNS — always on for every authenticated session.
        builders.add(
          (pos) => SettingsCard(
            title: S.current.dns,
            subtitle: S.current.dnsDesc,
            position: pos,
            trailing: const ReadOnlySwitch(value: true),
          ),
        );

        // Kill switch — supported only by the WireGuard tunnel, always on where it is.
        if (vpnProtocolStore.protocol == ProtocolType.wireguard &&
            splitTunnelStore.keepsKillSwitch(
              // Unlike `isConnected` also while the next config is fetched, with the tunnel still up.
              connected: vpnStore.vpnStatus != VpnConnectionStatus.disconnected,
            )) {
          builders.add(
            (pos) => SettingsCard(
              title: S.current.killSwitch,
              subtitle: S.current.killSwitchDesc,
              position: pos,
              trailing: const ReadOnlySwitch(value: true),
            ),
          );
        }

        final total = builders.length;
        if (total == 0) {
          return const SizedBox.shrink();
        }

        final cards = Column(
          children: [for (var i = 0; i < total; i++) builders[i](_cardPosition(i, total))],
        );

        return isDesktop
            ? Padding(
                padding: EdgeInsets.symmetric(horizontal: theme.spacing.xl3),
                child: cards,
              )
            : cards;
      },
    );
  }

  SettingsCardPosition _cardPosition(int index, int total) {
    if (total == 1) {
      return SettingsCardPosition.single;
    }
    if (index == 0) {
      return SettingsCardPosition.top;
    }
    if (index == total - 1) {
      return SettingsCardPosition.bottom;
    }
    return SettingsCardPosition.middle;
  }

  void _onConfirmResetApp({
    required BuildContext context,
    required AnalyticsStore analyticsStore,
    required VpnStore vpnStore,
    required VoidCallback handleToggleConnection,
  }) {
    analyticsStore.logEvent(AnalyticsEvent.resetApp);
    if (!vpnStore.isConnected) {
      _onResetApp(context, vpnStore, analyticsStore);
      return;
    }
    analyticsStore.logEvent(AnalyticsEvent.resetAppConfirmShown);
    shownConfirmationDialog(
      context,
      confirmText: S.current.resetBtn,
      cancelText: S.current.goBackButton,
      title: S.current.resetAppDialogTitle,
      supportingText: S.current.resetAppDialogContent,
      onConfirm: () {
        analyticsStore.logEvent(AnalyticsEvent.resetAppConfirm);
        _onResetApp(context, vpnStore, analyticsStore, handleToggleConnection);
      },
      onCancel: () {
        analyticsStore.logEvent(AnalyticsEvent.resetAppCancel);
      },
    );
  }

  Future<void> _onResetApp(
    BuildContext context,
    VpnStore vpnStore,
    AnalyticsStore analyticsStore, [
    VoidCallback? handleToggleConnection,
  ]) async {
    try {
      await vpnStore.resetApp();
      showSnackbar(
        S.current.resetAppSuccess,
        type: SnackbarType.success,
        action: handleToggleConnection != null
            ? IconButton(
                icon: const Icon(Icons.refresh, size: 16),
                onPressed: () {
                  snackbarKey.currentState?.clearSnackBars();
                  handleToggleConnection();
                },
              )
            : null,
      );
      analyticsStore.logEvent(AnalyticsEvent.resetAppSuccess);
    } catch (e, s) {
      showSnackbar(S.current.resetAppFailed);
      analyticsStore
        ..logEvent(AnalyticsEvent.resetAppError)
        ..logError(err: e, stack: s);
    }
  }
}
