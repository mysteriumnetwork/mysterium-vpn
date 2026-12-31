import 'package:circle_flags/circle_flags.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/extensions/extensions.dart';
import 'package:mysterium_vpn/common/extensions/vpn_location.dart';
import 'package:mysterium_vpn/common/hooks/hooks.dart';
import 'package:mysterium_vpn/generated/l10n.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn_design/mysterium_vpn_design.dart';

typedef ConnectionTileState = ({
  MainIpCardStatus status,
  String connectLabel,
  String disconnectLabel,
  String connectingLabel,
  String noConnectionTitle,
  String noConnectionDescription,
  VoidCallback? onToggle,
  VoidCallback onDismissPreview,
});

/// Names where a connect goes when the chosen location is unavailable.
String unavailableLocationAction(BuildContext context, VPNLocation? offered) => offered == null
    ? S.current.locationUnavailableAction
    : S.current.connectToLocationBtn(offered.getName(context));

ConnectionTileState useConnectionTileState(WidgetRef ref) {
  final context = useContext();
  final connectionDisplayStore = ref.watch(connectionDisplayStorePOD);
  final vpnStore = ref.watch(vpnStorePOD);
  final selectedLocationStore = ref.watch(selectedLocationStorePOD);
  final locationsStore = ref.watch(locationsStorePOD);
  final unavailableLocationsStore = ref.watch(unavailableLocationsStorePOD);
  final subscriptionStore = ref.watch(subscriptionStorePOD);
  final handleToggleConnection = useHandleToggleConnection();
  final handleUpgradePlan = useHandleUpgradePlan();
  final authSessionStore = ref.watch(authSessionStorePOD);

  final hasDifferentSelection = useComputedValue(
    () => connectionDisplayStore.hasDifferentSelection,
    [connectionDisplayStore],
  );
  final selectedLocation = useComputedValue(() => selectedLocationStore.value);
  final connectedLocation = useComputedValue(() => vpnStore.location, [vpnStore]);
  final isConnected = useComputedValue(() => vpnStore.isConnected, [vpnStore]);
  final isLoading = useComputedValue(() => connectionDisplayStore.isLoading, [
    connectionDisplayStore,
  ]);
  // Gates the button without claiming "Connecting…": until the first
  // subscription load lands we cannot tell a connect from an upsell, which is
  // what the "getting plan information" banner is reporting alongside it.
  final isSubscriptionLoading = useComputedValue(() => subscriptionStore.isSubscriptionLoading, [
    subscriptionStore,
  ]);
  final ipInfo = useComputedValue(() => connectionDisplayStore.connectionIP, [
    connectionDisplayStore,
  ]);
  final targetLocation = useComputedValue(() => connectionDisplayStore.targetLocation, [
    connectionDisplayStore,
  ]);
  final intent = useComputedValue(() => connectionDisplayStore.connectionIntent, [
    connectionDisplayStore,
  ]);
  final displayLocation = useComputedValue(() => connectionDisplayStore.displayLocation, [
    connectionDisplayStore,
  ]);
  final parentLocation = useComputedValue(() => connectionDisplayStore.parentLocation, [
    connectionDisplayStore,
  ]);
  final isLocationAvailable = useComputedValue(() => connectionDisplayStore.isLocationAvailable, [
    connectionDisplayStore,
  ]);
  final offeredLocation = useComputedValue(() => connectionDisplayStore.offeredLocation, [
    connectionDisplayStore,
  ]);
  final isDisconnecting = useComputedValue(() => vpnStore.isDisconnecting, [vpnStore]);
  final needsUpgrade = useComputedValue(() {
    // Read directly from MobX stores so the Computed tracks these dependencies.
    // Capturing intermediate hook variables would be stale (closure is fixed at initHook).
    final hasDiff = connectionDisplayStore.hasDifferentSelection;
    final selected = selectedLocationStore.value;
    final display = connectionDisplayStore.displayLocation;
    final intentLocation = hasDiff ? selected : display;
    // A live tunnel always offers disconnect: gating here would relabel the
    // card's only button "Upgrade" and strand a connected user whose pending
    // selection happens to be plan-gated.
    if (vpnStore.isConnected) {
      return false;
    }
    return intentLocation != null &&
        LocationMode.from(
              location: intentLocation,
              isAuthenticated: authSessionStore.status == AuthStatus.authenticated,
              residentialIPsAllowed: subscriptionStore.residentialIPsAllowed,
              cityLevelAllowed: subscriptionStore.cityLevelAllowed,
              hasResolvedPlan: subscriptionStore.hasResolvedPlan,
              unavailableLocations: unavailableLocationsStore.unavailableLocations,
              subscription: subscriptionStore.subscriptionFuture.value,
              isConnected: vpnStore.isConnected,
              isLoading: connectionDisplayStore.isLoading,
              vpnLocation: vpnStore.location,
              connectingLocation: null,
              isSubscriptionLoading: subscriptionStore.isSubscriptionLoading,
            ) ==
            LocationMode.unsupportedByPlan;
  }, [connectionDisplayStore, vpnStore, unavailableLocationsStore, subscriptionStore]);

  final MainIpCardStatus status;
  var noConnectionTitle = S.current.connectBestServer;
  var noConnectionDescription = S.current.orSelectCountryManually;
  final upgradeLabel = needsUpgrade ? S.current.subscriptionUpgrade : null;
  var connectLabel = upgradeLabel ?? S.current.connect;
  final disconnectLabel = upgradeLabel ?? S.current.disconnect;

  if (hasDifferentSelection) {
    final connected = connectedLocation!;
    final connectedParent = locationsStore.findParent(connected);
    final (country: connectedCountry, city: connectedCity) = locationDisplayNames(
      context,
      location: connected,
      parent: connectedParent,
    );

    final isSelectedUnavailable = unavailableLocationsStore.unavailableLocations.contains(
      selectedLocation,
    );
    final switchTo = isSelectedUnavailable ? offeredLocation : selectedLocation;
    final switchLabel = switchTo == null
        ? S.current.locationUnavailableAction
        : S.current.switchToLocationBtn(switchTo.getName(context));

    status = MainIpCardNewIpPreview(
      country: connectedCountry,
      countryIcon: CircleFlag(connected.countryCode, size: 40),
      city: connectedCity,
      ipAddress: ipInfo ?? '',
      previewCountry: selectedLocation!.getName(context),
      previewCountryIcon: CircleFlag(selectedLocation.countryCode, size: 32),
      switchLabel: switchLabel,
    );
  } else {
    final (:country, :city) = locationDisplayNames(
      context,
      location: displayLocation,
      parent: parentLocation,
    );

    if (displayLocation == null) {
      status = const MainIpCardNotConnected();
    } else if (!isLocationAvailable) {
      status = const MainIpCardNotConnected();
    } else if (isConnected) {
      status = MainIpCardConnected(
        country: country,
        countryIcon: CircleFlag(displayLocation.countryCode, size: 40),
        city: city,
        ipAddress: ipInfo ?? '',
      );
      // Before connecting, show the specific location the user picked (city or
      // state), not its parent country. For country-level picks this is the
      // country itself.
    } else if (isLoading) {
      status = MainIpCardConnecting(
        country: displayLocation.getName(context),
        countryIcon: CircleFlag(displayLocation.countryCode, size: 32),
        serviceQuality: displayLocation.ipType.localizedLabel,
      );
    } else {
      status = MainIpCardLocationSelected(
        country: displayLocation.getName(context),
        countryIcon: CircleFlag(displayLocation.countryCode, size: 32),
        serviceQuality: displayLocation.ipType.localizedLabel,
      );
    }

    if (displayLocation != null && !isLocationAvailable) {
      noConnectionTitle = S.current.locationUnavailableTitle(displayLocation.getName(context));
      noConnectionDescription = offeredLocation == null
          ? S.current.locationUnavailableSubtitle
          : S.current.cityUnavailableSubtitle;
      connectLabel = unavailableLocationAction(context, offeredLocation);
    }
  }

  // Only starting a connection depends on the entitlement. The card routes
  // disconnect through this same callback, and a live tunnel is proof enough —
  // the config reloads on every access-token change, so gating it there would
  // let a slow request strand the user connected.
  final entitlementUnknown = isSubscriptionLoading && !isConnected;
  final onToggle = isLoading || entitlementUnknown
      ? null
      : needsUpgrade
      ? handleUpgradePlan
      : () {
          // Already on the best server: asking for it again would disconnect.
          if (hasDifferentSelection &&
              intent != null &&
              intent == ref.read(userIntentsStorePOD).userIntent) {
            selectedLocationStore.value = null;
            return;
          }
          // The tap picks what the button names, so the card follows that connect.
          if (offeredLocation != null) {
            selectedLocationStore.value = offeredLocation;
          }
          handleToggleConnection(location: targetLocation, intent: intent);
        };

  final onDismissPreview = useCallback(() {
    selectedLocationStore.value = null;
  }, [selectedLocationStore]);

  return (
    status: status,
    connectLabel: connectLabel,
    disconnectLabel: disconnectLabel,
    connectingLabel: isDisconnecting ? S.current.disconnecting : S.current.connecting,
    noConnectionTitle: noConnectionTitle,
    noConnectionDescription: noConnectionDescription,
    onToggle: onToggle,
    onDismissPreview: onDismissPreview,
  );
}
