import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:mobx/mobx.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/hooks/hooks.dart';
import 'package:mysterium_vpn/common/ui/keys.dart';
import 'package:mysterium_vpn/generated/l10n.dart';
import 'package:mysterium_vpn/providers/service_providers.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';
import 'package:sliver_tools/sliver_tools.dart';

const _iconSize = 32.0;

/// The whole page: [header] scrolls away with the app list, the reconnect button stays in place.
class SplitTunnelPage extends StatelessWidget {
  const SplitTunnelPage({required this.header, required this.padding, super.key});

  final Widget header;

  /// Around the content below [header].
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: header),
            SliverPadding(padding: padding, sliver: const SplitTunnelSettings()),
          ],
        ),
      ),
      const SplitTunnelReconnectBar(),
    ],
  );
}

/// Turns split tunneling on and picks the apps that skip the VPN. A sliver, so the list is lazy.
class SplitTunnelSettings extends HookConsumerWidget {
  const SplitTunnelSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(splitTunnelStorePOD);
    final theme = Theme.of(context);
    final spacing = theme.spacing;
    final query = useState('');

    useEffect(() {
      // Past the build: it changes what this page observes.
      unawaited(Future.microtask(store.loadApps));
      return null;
    }, [store]);

    return Observer(
      builder: (_) {
        final active = store.isProtocolSupported && store.isOn;
        return MultiSliver(
          children: [
            SettingsCard(
              title: S.current.splitTunneling,
              // Not `subtitle`, which is cut to one line.
              subtitleWidget: Text(
                switch ((store.isAvailable, store.isProtocolSupported)) {
                  (false, _) => S.current.notAvailableMsg,
                  (_, false) => S.current.splitTunnelingNotWithOpenVpn,
                  _ => S.current.splitTunnelingToggleDesc,
                },
                style: theme.textStyles.textXs.regular.copyWith(color: theme.palette.textTertiary),
              ),
              trailing: Switch(
                key: K.splitTunnelSwitch,
                value: active,
                onChanged: store.isProtocolSupported && store.isAvailable && store.loaded
                    ? (value) {
                        HapticLevel.selection.fire();
                        // The search field goes with the list and comes back empty.
                        query.value = '';
                        unawaited(store.setEnabled(value: value));
                      }
                    : null,
              ),
            ),
            if (active) ...[
              SizedBox(height: spacing.md),
              MinimalAlert(
                message: S.current.splitTunnelingBlockNote,
                leadingIcon: UntitledUI.info_circle,
              ),
              _AppSearch(onChanged: (value) => query.value = value),
              SizedBox(height: spacing.md),
              _AppList(store: store, query: query.value.trim().toLowerCase()),
            ],
          ],
        );
      },
    );
  }
}

class _AppSearch extends StatelessWidget {
  const _AppSearch({required this.onChanged});

  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    // Up to the top once the list is laid out, or a small screen's keyboard covers what it finds.
    void moveUp() => WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) {
        unawaited(Scrollable.ensureVisible(context, duration: Durations.short4));
      }
    });

    return Padding(
      // Part of what moves up: a text field scrolls back to have some room above its caret.
      padding: EdgeInsets.only(top: Theme.of(context).spacing.md),
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: (focused) {
          if (focused) {
            moveUp();
          }
        },
        child: SearchField(
          placeholder: S.current.splitTunnelingSearch,
          onChanged: (value) {
            onChanged(value);
            moveUp();
          },
        ),
      ),
    );
  }
}

class _AppList extends StatelessWidget {
  const _AppList({required this.store, required this.query});

  final SplitTunnelStore store;
  final String query;

  @override
  Widget build(BuildContext context) => Observer(
    builder: (_) {
      final future = store.appsFuture;
      if (future?.status == FutureStatus.rejected) {
        return _Message(
          text: S.current.splitTunnelingLoadError,
          action: ButtonSecondary(
            onPressed: () => unawaited(store.loadApps()),
            child: Text(S.current.retryBtn),
          ),
        );
      }
      final all = future?.value;
      if (all == null) {
        return const Center(child: LoadingIndicator());
      }
      final apps = [
        for (final app in all)
          if ([app.name, app.packageName].any((it) => it.toLowerCase().contains(query))) app,
      ];
      if (apps.isEmpty) {
        return _Message(text: S.current.splitTunnelingNoResults);
      }
      return SliverList.builder(
        itemCount: apps.length,
        itemBuilder: (_, i) => _AppRow(
          key: Key('splitTunnelApp_${apps[i].packageName}'),
          store: store,
          app: apps[i],
          position: switch (i) {
            _ when apps.length == 1 => SettingsCardPosition.single,
            0 => SettingsCardPosition.top,
            _ when i == apps.length - 1 => SettingsCardPosition.bottom,
            _ => SettingsCardPosition.middle,
          },
        ),
      );
    },
  );
}

class _AppRow extends HookWidget {
  const _AppRow({required this.store, required this.app, required this.position, super.key});

  final SplitTunnelStore store;
  final InstalledApp app;
  final SettingsCardPosition position;

  @override
  Widget build(BuildContext context) {
    final icon = useFuture(useMemoized(() => store.icon(app.packageName), [store, app.packageName]))
        .data;

    return Observer(
      builder: (_) => SettingsCard(
        title: app.name,
        position: position,
        icon: icon == null
            ? const SizedBox.square(dimension: _iconSize)
            : Image.memory(icon, width: _iconSize, height: _iconSize),
        onTap: () {
          HapticLevel.selection.fire();
          unawaited(store.toggleApp(app.packageName));
        },
        // The row takes the taps and the focus.
        trailing: ExcludeFocus(
          child: IgnorePointer(
            child: Checkbox(value: store.selected.contains(app.packageName), onChanged: (_) {}),
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: theme.spacing.xl),
      child: Column(
        spacing: theme.spacing.md,
        children: [
          Text(
            text,
            textAlign: TextAlign.center,
            style: theme.textStyles.textSm.regular.copyWith(color: theme.palette.textTertiary),
          ),
          ?action,
        ],
      ),
    );
  }
}

/// Reconnects a running tunnel that was brought up with other settings.
class SplitTunnelReconnectBar extends HookConsumerWidget {
  const SplitTunnelReconnectBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(splitTunnelStorePOD);
    final vpnStore = ref.watch(vpnStorePOD);
    final analyticsStore = ref.read(analyticsStorePOD);
    final logger = ref.read(loggerPOD);
    final spacing = Theme.of(context).spacing;
    // The session leaves `connected` on the way, and the button stays to show progress.
    final reconnecting = useState(false);
    // There before it is needed: coming up with a pick, it would take the place of the tapped app.
    final shown = useComputedValue(
      () =>
          store.isProtocolSupported && vpnStore.isConnected && (store.isOn || store.needsReconnect),
      [store, vpnStore],
    );
    final due = useComputedValue(() => store.needsReconnect && !vpnStore.isLoading, [
      store,
      vpnStore,
    ]);

    Future<void> reconnect() async {
      analyticsStore.logEvent(AnalyticsEvent.splitTunnelReconnectClicked).ignore();
      reconnecting.value = true;
      try {
        await vpnStore.reconnectSession();
      } catch (e, stackTrace) {
        // The store shows its own failures, so anything landing here is unexpected.
        logger.warning('Reconnect for split tunneling failed', e, stackTrace);
      } finally {
        if (context.mounted) {
          reconnecting.value = false;
        }
      }
    }

    if (!shown && !reconnecting.value) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: EdgeInsets.all(spacing.md),
      child: SizedBox(
        width: double.infinity,
        child: ButtonPrimary(
          key: K.splitTunnelReconnect,
          size: ButtonSize.large,
          onPressed: due || reconnecting.value ? reconnect : null,
          loading: reconnecting.value ? const ButtonLoading() : null,
          child: Text(S.current.splitTunnelingReconnect),
        ),
      ),
    );
  }
}
