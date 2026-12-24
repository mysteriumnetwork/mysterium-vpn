import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mobx/mobx.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/hooks/hooks.dart';
import 'package:mysterium_vpn/common/hooks/is_authenticated_hook.dart';
import 'package:mysterium_vpn/components/components.dart';
import 'package:mysterium_vpn/gen/assets.gen.dart';
import 'package:mysterium_vpn/generated/l10n.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/views/home/home_state.dart';
import 'package:mysterium_vpn/views/locations/components/components.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';
import 'package:sliver_tools/sliver_tools.dart';

class LocationsSliverView extends HookConsumerWidget {
  const LocationsSliverView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final analyticsStore = ref.watch(analyticsStorePOD);
    final locationsStore = ref.watch(locationsStorePOD);
    final recentLocationsStore = ref.watch(recentLocationsStorePOD);
    final locationsQueryStore = ref.watch(locationsQueryStorePOD);

    final handleToggleConnection = useHandleToggleConnection();

    void handleTabChanged(LocationsTab tab) {
      analyticsStore.logTabChange(tab);
      locationsQueryStore.selectTab(tab);
    }

    void handleLocationTapped(VPNLocation location) {
      handleToggleConnection(location: location);
    }

    void handleRecentLocationTapped(VPNLocation location) {
      handleToggleConnection(
        location: location,
        selectEvent: (connected) =>
            connected ? AnalyticsEvent.disconnectRecents : AnalyticsEvent.connectRecents,
      );
    }

    return Observer(
      builder: (context) {
        final locationType = locationsQueryStore.ipType;
        final tab = locationsQueryStore.tab;
        final future = locationsStore.locationsFuture;
        final locations = locationsStore.locations;
        final topLocations = locationsStore.topLocations;
        final recentLocations = recentLocationsStore.value;
        final hasNoServers = locationsStore.hasNoServers;

        return _Body(
          future: future,
          hasNoServers: hasNoServers,
          recentLocations: recentLocations,
          locationType: locationType,
          tab: tab,
          locations: locations,
          topLocations: topLocations,
          onRecentLocationTapped: handleRecentLocationTapped,
          onTabChanged: handleTabChanged,
          onLocationTapped: handleLocationTapped,
        );
      },
    );
  }
}

class _Body extends HookConsumerWidget {
  const _Body({
    required this.future,
    required this.hasNoServers,
    required this.recentLocations,
    required this.locationType,
    required this.tab,
    required this.locations,
    required this.topLocations,
    required this.onRecentLocationTapped,
    required this.onTabChanged,
    required this.onLocationTapped,
  });

  final ObservableFuture<VPNLocations> future;
  final bool hasNoServers;
  final List<VPNLocation> recentLocations;
  final IPType locationType;
  final LocationsTab tab;
  final List<VPNLocation> locations;
  final List<VPNLocation> topLocations;
  final void Function(VPNLocation) onRecentLocationTapped;
  final void Function(LocationsTab) onTabChanged;
  final void Function(VPNLocation) onLocationTapped;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vpnStore = ref.watch(vpnStorePOD);
    final connectedLocation = useComputedValue(
      () => vpnStore.isConnected ? vpnStore.location : null,
      [vpnStore],
    );
    // `location` still reports the old tunnel while switching, so prefer the
    // one being connected to; fall back for a plain disconnect.
    final connectingLocation = useComputedValue(
      () => vpnStore.isLoading ? (vpnStore.connectingLocation ?? vpnStore.location) : null,
      [vpnStore],
    );
    final connectionInFlight = useComputedValue(() => vpnStore.isLoading, [vpnStore]);
    final locationsStore = ref.watch(locationsStorePOD);
    final recentLocationsStore = ref.watch(recentLocationsStorePOD);
    final remoteConfigStore = ref.watch(remoteConfigStorePOD);
    final userIntentsStore = ref.watch(userIntentsStorePOD);
    final locationsQueryStore = ref.watch(locationsQueryStorePOD);
    final isAuthenticated = useIsAuthenticated();
    final recentsFutureStatus = useComputedValue(() => recentLocationsStore.future.status, [
      recentLocationsStore,
    ]);
    final isSearching = useComputedValue(() => locationsQueryStore.searchTrimmed.isNotEmpty);
    final showUserIntents = useComputedValue(
      () =>
          remoteConfigStore.showUserIntents &&
          (userIntentsStore.intents.isNotEmpty ||
              userIntentsStore.intentsFuture.status == FutureStatus.pending),
      [userIntentsStore],
    );
    final theme = Theme.of(context);
    final horizontalPadding = ScreenType.of(context) >= ScreenType.tablet ? theme.spacing.xl3 : 0.0;
    final sectionGap = theme.spacing.xl3;

    if (hasNoServers) {
      return MultiSliver(
        children: [
          SliverPadding(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: theme.spacing.xl3,
            ),
            sliver: const SliverToBoxAdapter(child: LocationsNoServersError()),
          ),
        ],
      );
    }
    if (future.value != null) {
      return MultiSliver(
        children: [
          if (!isSearching) ...[
            if (isAuthenticated && recentsFutureStatus == FutureStatus.pending) ...[
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                sliver: const RecentLocationsLoading(),
              ),
              SizedBox(height: sectionGap),
            ] else if (recentLocations.isNotEmpty) ...[
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                sliver: _RecentLocations(
                  recentLocations: recentLocations,
                  onLocationTapped: onRecentLocationTapped,
                  connectedLocation: connectedLocation,
                  connectingLocation: connectingLocation,
                  isLoading: connectionInFlight,
                ),
              ),
              SizedBox(height: sectionGap),
            ],
            if (showUserIntents)
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                sliver: const _UserIntent(),
              ),
            if (showUserIntents) SizedBox(height: theme.spacing.xl),
          ],
          _Locations(
            locations: locations,
            topLocations: topLocations,
            locationType: locationType,
            tab: tab,
            onTabChanged: onTabChanged,
            onLocationTapped: onLocationTapped,
          ),
        ],
      );
    }
    if (future.status == FutureStatus.pending) {
      // Mirror the loaded content's horizontal insets so skeletons don't
      // span wider than the items they stand in for.
      return MultiSliver(
        children: [
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            sliver: const RecentLocationsLoading(),
          ),
          SizedBox(height: theme.spacing.xl2),
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            sliver: const LocationsSliverLoading(),
          ),
        ],
      );
    }

    return MultiSliver(
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 260),
          child: RetryWidget(
            asset: Asset.icons.globe,
            onRetry: locationsStore.refresh,
            error: future.error,
          ),
        ),
      ],
    );
  }
}

class _UserIntent extends HookConsumerWidget {
  const _UserIntent();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vpnStore = ref.watch(vpnStorePOD);
    final userIntentsStore = ref.watch(userIntentsStorePOD);
    final locationsStore = ref.watch(locationsStorePOD);
    final locationsEmpty = useComputedValue(() => locationsStore.isEmpty, [locationsStore]);
    final isLoading = useComputedValue(
      () =>
          vpnStore.connectionStatus == VpnConnectionStatus.connecting ||
          vpnStore.connectionStatus == VpnConnectionStatus.disconnecting,
      [vpnStore],
    );

    final intents = useComputedValue(() => userIntentsStore.intentsFuture.value, [
      userIntentsStore,
    ]);
    final selected = useComputedValue(() => userIntentsStore.userIntent, [userIntentsStore]);
    final handleToggleConnection = useHandleToggleConnection();
    final theme = Theme.of(context);
    return MultiSliver(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: theme.spacing.s,
          children: [
            Flexible(
              child: Text(
                S.current.userIntentLabel,
                style: theme.textStyles.textMd.semibold.copyWith(color: theme.palette.textTertiary),
              ),
            ),
            const UserIntentTooltip(),
          ],
        ),
        SizedBox(height: theme.spacing.md),
        UserIntentPicker(
          items: intents?.toList(),
          onChanged: isLoading || (locationsEmpty ?? true)
              ? null
              : (value) => handleToggleConnection(intent: value),
          value: selected,
        ),
      ],
    );
  }
}

class _RecentLocations extends StatelessWidget {
  const _RecentLocations({
    required this.recentLocations,
    required this.onLocationTapped,
    this.connectedLocation,
    this.connectingLocation,
    this.isLoading = false,
  });

  final List<VPNLocation> recentLocations;
  final void Function(VPNLocation) onLocationTapped;
  final VPNLocation? connectedLocation;
  final VPNLocation? connectingLocation;
  final bool isLoading;

  @override
  Widget build(BuildContext context) => SliverToBoxAdapter(
    child: LocationsHorizontalList(
      title: S.current.recentLocations,
      items: recentLocations,
      onItemPressed: onLocationTapped,
      connectedLocation: connectedLocation,
      connectingLocation: connectingLocation,
      isLoading: isLoading,
    ),
  );
}

class _Locations extends HookConsumerWidget {
  const _Locations({
    required this.locations,
    required this.topLocations,
    required this.locationType,
    required this.tab,
    required this.onTabChanged,
    required this.onLocationTapped,
  });

  final List<VPNLocation> locations;
  final List<VPNLocation> topLocations;
  final IPType locationType;
  final LocationsTab tab;
  final void Function(LocationsTab) onTabChanged;
  final void Function(VPNLocation) onLocationTapped;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locationsQueryStore = ref.watch(locationsQueryStorePOD);
    final locationsStore = ref.watch(locationsStorePOD);
    final remoteConfigStore = ref.watch(remoteConfigStorePOD);
    final favoriteIpsStore = ref.watch(favoriteIpsStorePOD);
    final showRefreshButton = remoteConfigStore.locationsRefreshButtonEnabled;
    final theme = Theme.of(context);

    final typeSwitcherKey = ref.watch(homeStateProvider.select((it) => it.typeSwitcherKey));
    final locationsKey = ref.watch(homeStateProvider.select((it) => it.locationsKey));
    final searchKeyword = useComputedValue(() => locationsQueryStore.searchTrimmed);
    final isEmpty = useComputedValue(() => locationsStore.isEmpty, [locationsStore]);
    final isAuthenticated = useIsAuthenticated();
    final showFavoritesTab =
        useComputedValue(() => remoteConfigStore.favoriteLocationsEnabled) && isAuthenticated;
    // locationsStore.locationTypes / favoriteIpsStore.isEnabled are read inside
    // the Observer below, not via useComputedValue: locationTypes returns a
    // fresh list each recomputation, so a widget-level computed would rebuild
    // this whole sliver (including the full country list) on every refresh.
    final innerHorizontalPadding = ScreenType.of(context) >= ScreenType.tablet
        ? theme.spacing.xl3
        : 0.0;

    useAutoSelectIPType();

    // Used by LocationsSliverList to offset scroll-to-selected below the
    // pinned header so the selected item isn't hidden behind it.
    final stickyKey = useMemoized(GlobalKey.new);

    // When the tab is hidden (e.g. after logout while it was selected), fall
    // back to the underlying IP-type tab so switcher and content agree.
    final effectiveTab = showFavoritesTab ? tab : LocationsTab.fromIPType(locationType);
    final onFavoritesTab = effectiveTab == LocationsTab.favorite;

    List<LocationsTab> tabsFor(List<IPType> types) => [
      for (final type in types) LocationsTab.fromIPType(type),
      if (showFavoritesTab) LocationsTab.favorite,
    ];

    return MultiSliver(
      children: [
        SliverPinnedHeader(
          child: SizedBox(
            key: stickyKey,
            child: Observer(
              builder: (context) {
                final tabs = tabsFor(locationsStore.locationTypes);
                final favoritesLocked = !favoriteIpsStore.isEnabled;
                return LocationTypeSwitcher(
                  key: typeSwitcherKey,
                  value: effectiveTab,
                  options: tabs,
                  favoriteLocked: favoritesLocked,
                  onChanged: onTabChanged,
                  activeTabTrailing: showRefreshButton && (!favoritesLocked || !onFavoritesTab)
                      ? LocationsRefreshIconButton(tab: effectiveTab)
                      : null,
                );
              },
            ),
          ),
        ),
        SliverClip(
          child: SliverStack(
            children: [
              SliverPositioned.fill(
                // Own Observer: the corners depend on the tab list, and only
                // this box should rebuild when the available types change.
                child: Observer(
                  builder: (context) {
                    final tabs = tabsFor(locationsStore.locationTypes);
                    return LocationsContainer(
                      key: locationsKey,
                      // The corner under the active tab flattens when that tab
                      // sits at the row's edge.
                      flattenTopLeft: tabs.firstOrNull == effectiveTab,
                      flattenTopRight: tabs.lastOrNull == effectiveTab,
                    );
                  },
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.symmetric(
                  horizontal: innerHorizontalPadding,
                  vertical: theme.spacing.md,
                ),
                sliver: MultiSliver(
                  children: [
                    if (onFavoritesTab)
                      const FavoriteIpsSliver()
                    else ...[
                      if (searchKeyword.isEmpty)
                        switch (locationType) {
                          IPType.datacenter => LocationsDisclaimer.dataCenter(),
                          _ => LocationsDisclaimer.residential(),
                        },
                      // Shown during search too — the rows stay gated, and this
                      // card is the only thing that explains why.
                      PlanUpgradeNotice(locationType: locationType),
                      ScrollableLocationsSliverList(
                        items: locations,
                        onItemPressed: onLocationTapped,
                        stickyHeaderKey: stickyKey,
                      ),
                      if ((isEmpty ?? false) && searchKeyword.isNotEmpty)
                        SliverLayoutBuilder(
                          builder: (context, sliverConstraints) => SliverToBoxAdapter(
                            child: LocationsEmptySearchResult(
                              availableHeight: sliverConstraints.remainingPaintExtent,
                              onClear: () =>
                                  locationsQueryStore.setSearch('', debounce: Duration.zero),
                            ),
                          ),
                        ),
                      if ((isEmpty ?? false) && searchKeyword.isEmpty) const LocationItemEmpty(),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
