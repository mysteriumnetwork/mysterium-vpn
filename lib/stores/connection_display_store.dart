import 'package:mobx/mobx.dart';
import 'package:mysterium_vpn/common/extensions/vpn_location.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/stores/stores.dart';

part 'connection_display_store.g.dart';

class ConnectionDisplayStore = _ConnectionDisplayStore with _$ConnectionDisplayStore;

abstract class _ConnectionDisplayStore with Store {
  _ConnectionDisplayStore(
    this._vpnStore,
    this._locationsStore,
    this._selectedLocationStore,
    this._unavailableLocationsStore,
  );

  final VpnStore _vpnStore;
  final LocationsStore _locationsStore;
  final SelectedLocationStore _selectedLocationStore;
  final UnavailableLocationsStore _unavailableLocationsStore;

  /// The location to display in the UI
  @computed
  VPNLocation? get displayLocation {
    final selectedLocation = _selectedLocationStore.value;
    final location = _vpnStore.location;
    final connectingLocation = _vpnStore.connectingLocation;
    final potentialLocation = _vpnStore.potentialLocation;

    final result = selectedLocation ?? location ?? connectingLocation ?? potentialLocation;

    if (result == VPNLocation.closest) {
      return null;
    }

    return result;
  }

  /// The parent location (country) of the current display location
  @computed
  VPNLocation? get parentLocation {
    if (displayLocation == null) {
      return null;
    }
    return _locationsStore.findParent(displayLocation!);
  }

  /// The location of the current connection (connected or connecting),
  /// falling back to [displayLocation] when there is none. Unlike
  /// [displayLocation], a pending selection never wins here — use this for
  /// surfaces that describe the connection itself (e.g. connection details).
  @computed
  VPNLocation? get connectedOrDisplayLocation {
    final location = _vpnStore.location ?? displayLocation;
    return location == VPNLocation.closest ? null : location;
  }

  /// The parent location (country) of [connectedOrDisplayLocation].
  @computed
  VPNLocation? get connectedParentLocation {
    final location = connectedOrDisplayLocation;
    return location == null ? null : _locationsStore.findParent(location);
  }

  /// The actual target location to connect to.
  /// If only the selected city is unavailable, returns [offeredLocation].
  /// If selected location is unavailable, returns parent location (country).
  /// If parent is also unavailable, returns null (will use best location).
  @computed
  VPNLocation? get targetLocation {
    final location = displayLocation;
    // A session stays the target, so that its button still disconnects.
    if (location == null || !_isUnavailable(location) || _isInUse(location)) {
      return location;
    }
    return offeredLocation ?? _availableParent;
  }

  /// What to offer by name while only the selected city is unavailable: the
  /// closest other city of its country, or the country when it lists no other.
  @computed
  VPNLocation? get offeredLocation {
    final city = displayLocation;
    // Not [parentLocation]: it keeps its old cities, as they do not count for equality.
    final country = city == null ? null : _locationsStore.findParent(city);
    if (city == null ||
        country == null ||
        _isUnavailable(country) ||
        _isInUse(city) ||
        !_unavailableLocationsStore.isOnlyCityUnavailable(city)) {
      return null;
    }
    final others = [
      for (final it in country.children ?? const <VPNLocation>[])
        if (it.isAvailable && !_isUnavailable(it) && !_isInUse(it)) it,
    ];
    return city.closestOf(others) ?? _availableParent;
  }

  /// Null as well for the country we are connected in: asking for it would disconnect.
  VPNLocation? get _availableParent => switch (parentLocation) {
    final parent? when !_isUnavailable(parent) && !_isInUse(parent) => parent,
    _ => null,
  };

  bool _isUnavailable(VPNLocation location) =>
      _unavailableLocationsStore.unavailableLocations.contains(location);

  /// Whether we are connected in [location], or a connect or refresh is at work there.
  bool _isInUse(VPNLocation location) =>
      (_vpnStore.isConnected || _vpnStore.isLoading) && location.covers(_vpnStore.location);

  /// Whether the display location is available for connection
  @computed
  bool get isLocationAvailable => displayLocation != null && displayLocation == targetLocation;

  /// The connection IP from the current VPN connection
  @computed
  String? get connectionIP => _vpnStore.vpnConnection?.connectionIP;

  /// Whether the VPN store is currently loading
  @computed
  bool get isLoading => _vpnStore.isLoading;

  /// The user intent for connecting (null for normal connection, bestSpeed for closest server)
  @computed
  UserIntent? get connectionIntent =>
      targetLocation == null && displayLocation != null ? UserIntent.bestSpeed : null;

  /// Whether the user has selected a location that differs from the currently
  /// connected one — i.e. a "switch" scenario.
  @computed
  bool get hasDifferentSelection {
    final selected = _selectedLocationStore.value;
    final connected = _vpnStore.location;
    if (!_vpnStore.isConnected || selected == null || connected == null) {
      return false;
    }
    return connected != VPNLocation.closest && !selected.covers(connected);
  }
}
