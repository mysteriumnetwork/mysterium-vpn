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
import 'package:mysterium_vpn/common/ui/ui.dart';
import 'package:mysterium_vpn/generated/l10n.dart';
import 'package:mysterium_vpn/providers/service_providers.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:mysterium_vpn/views/settings/settings_picker_card.dart';
import 'package:mysterium_vpn/views/settings/split_tunnel_card.dart';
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
        // Or the focus goes back and forth between the button and the apps below the visible ones.
        child: FocusTraversalGroup(
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: header),
              SliverPadding(padding: padding, sliver: const SplitTunnelSettings()),
            ],
          ),
        ),
      ),
      const SplitTunnelReconnectBar(),
    ],
  );
}

/// Turns split tunneling on and picks its apps. A sliver, so the list is lazy.
class SplitTunnelSettings extends HookConsumerWidget {
  const SplitTunnelSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(splitTunnelStorePOD);
    final vpnStore = ref.watch(vpnStorePOD);
    final theme = Theme.of(context);
    final spacing = theme.spacing;
    final search = useTextEditingController();
    final query = useListenableSelector(search, () => search.text.trim().toLowerCase());

    useEffect(() {
      // Past the build: it changes what this page observes.
      unawaited(Future.microtask(store.loadApps));
      return null;
    }, [store]);

    return Observer(
      builder: (_) {
        final lock = store.isAvailable ? splitTunnelLock(store) : S.current.notAvailableMsg;
        final active = store.isProtocolSupported && store.isOn;
        return MultiSliver(
          children: [
            SettingsCard(
              title: S.current.splitTunneling,
              position: active && store.hasModes
                  ? SettingsCardPosition.top
                  : SettingsCardPosition.single,
              // Not `subtitle`, which is cut to one line.
              subtitleWidget: Text(
                lock ??
                    (store.hasModes
                        ? S.current.splitTunnelingModesDesc
                        : S.current.splitTunnelingToggleDesc),
                style: theme.textStyles.textXs.regular.copyWith(color: theme.palette.textTertiary),
              ),
              trailing: Switch(
                key: K.splitTunnelSwitch,
                value: active,
                onChanged: lock == null && store.loaded
                    ? (value) {
                        HapticLevel.selection.fire();
                        search.clear();
                        unawaited(store.setEnabled(value: value));
                      }
                    : null,
              ),
            ),
            if (active) ...[
              if (store.hasModes) _ModePicker(store: store),
              SizedBox(height: spacing.md),
              MinimalAlert(
                message: _note(store, connected: vpnStore.isConnected),
                leadingIcon: UntitledUI.info_circle,
              ),
              _AppSearch(store: store, controller: search),
              SizedBox(height: spacing.md),
              _AppList(store: store, query: query),
            ],
          ],
        );
      },
    );
  }
}

/// What else has to be known for the picks to do what they are meant to. The notes that hold either
/// way are there before the first pick, which would push the list down with them.
String _note(SplitTunnelStore store, {required bool connected}) =>
    store.platform == SplitTunnelPlatform.android
    ? S.current.splitTunnelingBlockNote
    : [
        if (store.mode == SplitTunnelMode.include)
          if (store.selectedInstalled.isNotEmpty)
            S.current.splitTunnelingIncludeNote
          // Until then the running tunnel is for the apps picked before.
          else if (connected && store.needsReconnect)
            S.current.splitTunnelingReconnect
          else
            S.current.splitTunnelingIncludeNone,
        S.current.splitTunnelingWebViewNote,
        S.current.splitTunnelingNamesNote,
      ].join('\n');

class _ModePicker extends StatelessWidget {
  const _ModePicker({required this.store});

  final SplitTunnelStore store;

  @override
  Widget build(BuildContext context) => Observer(
    builder: (_) => SettingsPickerCard<SplitTunnelMode>(
      key: K.splitTunnelModeCard,
      title: S.current.splitTunnelingMode,
      position: SettingsCardPosition.bottom,
      value: store.mode,
      items: store.platform!.modes,
      labelOf: (mode) => switch (mode) {
        SplitTunnelMode.exclude => S.current.splitTunnelingExclude,
        SplitTunnelMode.include => S.current.splitTunnelingInclude,
      },
      onChanged: (mode) {
        HapticLevel.selection.fire();
        unawaited(store.setMode(mode));
      },
      sheetKey: K.splitTunnelModeSheet,
      itemKeyOf: (mode) => Key('splitTunnelModeOption_${mode.name}'),
    ),
  );
}

class _AppSearch extends StatelessWidget {
  const _AppSearch({required this.store, required this.controller});

  final SplitTunnelStore store;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final spacing = Theme.of(context).spacing;
    final isWindows = store.platform == SplitTunnelPlatform.windows;
    // Up to the top once the list is laid out, or a small screen's keyboard covers what it finds.
    void moveUp() {
      // No keyboard there, and the field would jump away from the mouse.
      if (isWindows) {
        return;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          unawaited(Scrollable.ensureVisible(context, duration: Durations.short4));
        }
      });
    }

    return Padding(
      // Part of what moves up: a text field scrolls back to have some room above its caret.
      padding: EdgeInsets.only(top: spacing.md),
      child: Row(
        spacing: spacing.md,
        children: [
          Expanded(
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
                controller: controller,
                onChanged: (_) => moveUp(),
              ),
            ),
          ),
          // The added app is on top of the whole list.
          if (isWindows) _AddButton(store: store, onAdded: controller.clear),
        ],
      ),
    );
  }
}

/// For a program that is not in the list.
class _AddButton extends HookWidget {
  const _AddButton({required this.store, required this.onAdded});

  final SplitTunnelStore store;
  final VoidCallback onAdded;

  @override
  Widget build(BuildContext context) {
    final adding = useState(false);

    Future<void> add() async {
      adding.value = true;
      final added = await store.addApp();
      if (added == false) {
        showSnackbar(S.current.splitTunnelingAddError);
      }
      if (!context.mounted) {
        return;
      }
      adding.value = false;
      if (added ?? false) {
        onAdded();
      }
    }

    return Observer(
      builder: (_) => ButtonSecondary(
        key: K.splitTunnelAdd,
        leading: const Icon(UntitledUI.plus),
        // Without the list, the added app would look like all there is.
        onPressed: store.appsFuture?.value == null || adding.value ? null : add,
        child: Text(S.current.splitTunnelingAdd),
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
          // One that was added by hand is there while it is picked.
          if (app.file == null || store.selected.contains(app.id))
            // Of a path the file only: in the folders there is `Program Files` and the like.
            if ([app.name, app.id.split(r'\').last].any((it) => it.toLowerCase().contains(query)))
              app,
      ];
      if (apps.isEmpty) {
        return _Message(text: S.current.splitTunnelingNoResults);
      }
      return SliverList.builder(
        itemCount: apps.length,
        itemBuilder: (_, i) => _AppRow(
          key: Key('splitTunnelApp_${apps[i].id}'),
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
    final bytes = useFuture(useMemoized(() => store.icon(app), [store, app.id])).data;
    final icon = bytes == null
        ? const SizedBox.square(dimension: _iconSize)
        // On Windows a row with an image in it would be one for a screen reader, not a checkbox.
        : Image.memory(bytes, width: _iconSize, height: _iconSize, excludeFromSemantics: true);

    void toggle() {
      HapticLevel.selection.fire();
      unawaited(store.toggleApp(app.id));
    }

    // The others are whole apps, this is one that was added by hand.
    if (app.file case final file?) {
      return SettingsCard(
        title: app.name,
        subtitle: S.current.splitTunnelingOnlyFile(file),
        position: position,
        icon: icon,
        trailing: IconButton(
          icon: const Icon(UntitledUI.x_close, size: 20),
          tooltip: S.current.splitTunnelingRemove,
          onPressed: toggle,
        ),
      );
    }
    return Observer(
      // A screen reader says the name and whether it is picked at once.
      builder: (_) => MergeSemantics(
        child: SettingsCard(
          title: app.name,
          position: position,
          icon: icon,
          onTap: toggle,
          // The row takes the taps and the focus.
          trailing: ExcludeFocus(
            child: IgnorePointer(
              child: Checkbox(value: store.selected.contains(app.id), onChanged: (_) {}),
            ),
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
      // The spinner keeps the mouse away, but not the keyboard.
      if (reconnecting.value) {
        return;
      }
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
