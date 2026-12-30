import 'dart:async';

import 'package:beamer/beamer.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/extensions/extensions.dart';
import 'package:mysterium_vpn/common/hooks/hooks.dart';
import 'package:mysterium_vpn/common/ui/keys.dart';
import 'package:mysterium_vpn/components/components.dart';
import 'package:mysterium_vpn/generated/l10n.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/views/home/arrowed_progress_card.dart';
import 'package:mysterium_vpn/views/home/home_state.dart';
import 'package:mysterium_vpn/views/home/home_tab_labels.dart';
import 'package:mysterium_vpn/views/home/tabs/home_locations_tab.dart';
import 'package:mysterium_vpn/views/home/tabs/home_map_tab.dart';
import 'package:mysterium_vpn/views/home/tabs/home_products_tab/home_products_tab.dart';
import 'package:mysterium_vpn/views/settings/setting_category.dart';
import 'package:mysterium_vpn/views/settings/settings_mobile_view.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';
import 'package:showcaseview/showcaseview.dart';

class HomeMobileScaffold extends HookConsumerWidget {
  const HomeMobileScaffold({super.key});

  static Widget _pageFor(HomeTab tab) => switch (tab) {
    HomeTab.map => const HomeMapTab(),
    HomeTab.locations => const HomeLocationsTab(),
    HomeTab.products => const HomeProductsTab(),
    HomeTab.settings => const SettingsMobileView(),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(homeTabsStorePOD);
    final selected = useComputedValue(() => store.selected, [store]);
    final settingsSubPage = useComputedValue(() => store.settingsSubPage, [store]);

    final tabs = HomeTab.mobileTabs();
    final selectedIndex = tabs.indexOf(selected).clamp(0, tabs.length - 1);
    final inSettingsSubPage = selected == HomeTab.settings && settingsSubPage != null;
    final homeState = ref.watch(homeStateProvider);

    return PopScope(
      canPop: !inSettingsSubPage,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && inSettingsSubPage) {
          store.closeSettingsSubPage();
        }
      },
      child: Column(
        children: [
          // Products tab supplies its own full-bleed layout.
          if (selected != HomeTab.products || inSettingsSubPage)
            _MobileTabHeader(
              tab: selected,
              onBack: inSettingsSubPage ? store.closeSettingsSubPage : null,
              backLabel: settingsSubPage?.parent?.label ?? S.current.backToSettingsLbl,
            ),
          Expanded(
            child: IndexedStack(
              index: selectedIndex,
              children: [for (final tab in tabs) _pageFor(tab)],
            ),
          ),
          BottomNavBar(
            selectedIndex: selectedIndex,
            itemWrapper: ({required context, required index, required item, required child}) {
              final step = [
                SubscriptionOnboardingStep.map,
                SubscriptionOnboardingStep.locations,
                SubscriptionOnboardingStep.products,
                SubscriptionOnboardingStep.settings,
              ][index];
              const tabKeys = [K.mapTab, K.locationsTab, K.productsTab, K.settingsTab];
              return ArrowedProgressCard(
                key: tabKeys[index],
                step: step,
                tooltipPosition: TooltipPosition.top,
                child: child,
              );
            },
            onDestinationSelected: (i) {
              final tab = tabs[i];
              // Re-tapping the active Locations tab returns the list to the top.
              if (tab == HomeTab.locations && store.selected == tab) {
                unawaited(homeState.locationsScrollController?.animateToTop() ?? Future.value());
                return;
              }
              if (!store.trySelect(tab)) {
                Beamer.of(context).beamToNamed(Routes.platformLogin.path);
              }
            },
            items: [for (final tab in tabs) BottomNavBarItem(icon: tab.icon, label: tab.label())],
          ),
        ],
      ),
    );
  }
}

class _MobileTabHeader extends StatelessWidget {
  const _MobileTabHeader({required this.tab, required this.backLabel, this.onBack});

  final HomeTab tab;
  final VoidCallback? onBack;

  /// Names where [onBack] leads.
  final String backLabel;

  @override
  Widget build(BuildContext context) {
    const actions = [HelpSupportIconButton(), NewsCenterBellButton()];
    final theme = Theme.of(context);

    if (onBack != null) {
      return Header(
        backgroundColor: theme.palette.bgSidePanel,
        backLabel: backLabel,
        showBackButton: true,
        onBackPressed: onBack,
      );
    }

    if (tab == HomeTab.map) {
      return Header.logo(showBackButton: false, actions: actions);
    }

    return Header(
      showBackButton: false,
      backgroundColor: theme.palette.bgSidePanel,
      title: Text(
        tab.label(),
        style: theme.textStyles.displayXlg.semibold.copyWith(
          color: theme.palette.textPrimary,
          fontSize: 24,
          height: 28 / 24,
        ),
      ),
      actions: actions,
    );
  }
}
