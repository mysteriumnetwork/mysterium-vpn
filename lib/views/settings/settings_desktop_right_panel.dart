import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/hooks/hooks.dart';
import 'package:mysterium_vpn/components/components.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/views/settings/setting_category.dart';
import 'package:mysterium_vpn/views/settings/split_tunnel_settings.dart';
import 'package:mysterium_vpn/views/settings/version_update_setting.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';

/// Mirrors the constant in `settings_desktop_left_panel.dart` — the desktop
/// view always has a category selected, while mobile starts on the main list
/// (sub-page = null). Falling back here keeps the right panel populated on
/// first load.
const _defaultDesktopCategory = SettingCategory.account;

class SettingsDesktopRightPanel extends HookConsumerWidget {
  const SettingsDesktopRightPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tabsStore = ref.watch(homeTabsStorePOD);
    final settingCategory = useComputedValue(
      () => tabsStore.settingsSubPage ?? _defaultDesktopCategory,
      [tabsStore],
    );
    // The left panel leads to every other page, and stays mounted behind the other tabs.
    final nested = useComputedValue(
      () => tabsStore.selected == HomeTab.settings && tabsStore.settingsSubPage?.parent != null,
      [tabsStore],
    );
    final theme = Theme.of(context);
    final header = [
      _ContentPanelHeader(category: settingCategory, onBack: tabsStore.closeSettingsSubPage),
      const PromoBanner(),
      const AppVersionUpdateSetting(),
    ];

    return PopScope(
      canPop: !nested,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && nested) {
          tabsStore.closeSettingsSubPage();
        }
      },
      child: ColoredBox(
        color: theme.palette.bgPrimary,
        child: settingCategory == SettingCategory.splitTunneling
            ? SafeArea(
                top: false,
                child: SplitTunnelPage(
                  header: Column(crossAxisAlignment: CrossAxisAlignment.start, children: header),
                  padding: EdgeInsets.symmetric(horizontal: theme.spacing.xl3),
                ),
              )
            : SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [...header, settingCategory.content],
                ),
              ),
      ),
    );
  }
}

class _ContentPanelHeader extends StatelessWidget {
  const _ContentPanelHeader({required this.category, required this.onBack});

  final SettingCategory category;

  /// Offered on a page that opens from another one.
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: theme.spacing.xl3, vertical: theme.spacing.xl2),
      child: Row(
        spacing: theme.spacing.s,
        children: [
          if (category.parent case final parent?)
            IconButton(
              tooltip: parent.label,
              onPressed: onBack,
              icon: Icon(UntitledUI.arrow_narrow_left, size: 24, color: theme.palette.iconPrimary),
            ),
          Flexible(
            child: Text(
              category.label,
              style: theme.textStyles.textLg.semibold.copyWith(color: theme.palette.textTertiary),
            ),
          ),
        ],
      ),
    );
  }
}
