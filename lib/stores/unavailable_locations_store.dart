import 'dart:async';

import 'package:mobx/mobx.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/utils/utils.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/stores/stores.dart';

part 'unavailable_locations_store.g.dart';

class UnavailableLocationsStore = _UnavailableLocationsStore with _$UnavailableLocationsStore;

abstract class _UnavailableLocationsStore with Store, Disposeable {
  _UnavailableLocationsStore(this._locationsStore) {
    _locationsReactionDisposer = reaction((_) => _listedLocations, _clearListed);
  }

  /// A refused connect knows better than a list fetched right after it.
  static const _refusalHold = Duration(minutes: 1);

  final LocationsStore _locationsStore;
  late final ReactionDisposer _locationsReactionDisposer;

  @readonly
  late Set<VPNLocation> _unavailableLocations = const <VPNLocation>{};

  final _refusals = <VPNLocation, ({Timer hold, VPNLocations? list, bool onlyCity})>{};

  /// What the lists have as available.
  Set<VPNLocation> get _listedLocations => {
    ...?_locationsStore.dcLocationsFuture.value?.allLocationsFlattened,
    ...?_locationsStore.residentialLocationsFuture.value?.allLocationsFlattened,
  }.where((it) => it.isAvailable).toSet();

  VPNLocations? _listOf(VPNLocation location) => switch (location.ipType) {
    IPType.residential => _locationsStore.residentialLocationsFuture.value,
    _ => _locationsStore.dcLocationsFuture.value,
  };

  /// Whether the refusal of [location] still counts for more than the list that has it.
  bool _isRefusalNewer(VPNLocation location) {
    final refusal = _refusals[location];
    return refusal != null && (refusal.hold.isActive || identical(refusal.list, _listOf(location)));
  }

  /// Drops the marks that [listed] disproves.
  @action
  void _clearListed(Set<VPNLocation> listed) {
    _unavailableLocations = _unavailableLocations
        .where((it) => !listed.contains(it) || _isRefusalNewer(it))
        .toSet();
  }

  /// Whether [location] is a city that is gone while its country still has servers.
  bool isOnlyCityUnavailable(VPNLocation location) =>
      _unavailableLocations.contains(location) && (_refusals[location]?.onlyCity ?? false);

  @action
  void toggleAvailability(VPNLocation location, {bool? availability, bool onlyCity = false}) {
    availability ??= !_unavailableLocations.contains(location);
    _refusals.remove(location)?.hold.cancel();
    if (availability) {
      _unavailableLocations = _unavailableLocations.where((l) => l != location).toSet();
    } else {
      _refusals[location] = (
        hold: Timer(_refusalHold, () => _clearListed(_listedLocations)),
        list: _listOf(location),
        onlyCity: onlyCity && !location.isCountry,
      );
      _unavailableLocations = {..._unavailableLocations, location};
    }
  }

  void _forgetRefusals() {
    for (final refusal in _refusals.values) {
      refusal.hold.cancel();
    }
    _refusals.clear();
  }

  @action
  void clear() {
    _forgetRefusals();
    _unavailableLocations = const <VPNLocation>{};
  }

  @override
  void dispose() {
    _locationsReactionDisposer();
    _forgetRefusals();
  }
}
