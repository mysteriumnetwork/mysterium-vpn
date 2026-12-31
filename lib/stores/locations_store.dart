import 'dart:async';

import 'package:collection/collection.dart';
import 'package:mobx/mobx.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/exceptions/exceptions.dart';
import 'package:mysterium_vpn/common/utils/utils.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/repositories/repositories.dart';
import 'package:mysterium_vpn/services/services.dart';
import 'package:mysterium_vpn/stores/stores.dart';
import 'package:talker/talker.dart';

part 'locations_store.g.dart';

class LocationsStore = _LocationsStore with _$LocationsStore;

/// The `_LocationsStore` class is responsible for managing and caching VPN location data.
/// It provides functionality for:
/// - Loading and caching location lists (datacenter and residential).
/// - Keeping an up-to-date in-memory view of locations using MobX.
/// - Auto-refreshing location data from the backend at a configurable interval.
/// - Providing filtered and computed projections for the UI
abstract class _LocationsStore with Store {
  _LocationsStore(
    this._repository,
    this._filter,
    this._locationsService,
    this._logger,
    this._config,
    this._query,
    this._locale,
    this._authSessionStore, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    // Started here, not on first read, which can come later.
    final dcFetch = _fetch(IPType.datacenter);
    final residentialFetch = _fetch(IPType.residential);
    _dcLocationsFuture = ObservableFuture(dcFetch);
    _residentialLocationsFuture = ObservableFuture(residentialFetch);
    _commitLaunchFetch(IPType.datacenter, dcFetch).ignore();
    _commitLaunchFetch(IPType.residential, residentialFetch).ignore();

    // Attach watchers to listen for database changes and update observable futures.
    // These watchers are all disposed of in the dispose method to avoid memory leaks.
    _streamSubscriptions = [
      // Watch for changes in residential locations and update the value of observable future.
      _repository
          .watch(IPType.residential)
          .listen((it) => _residentialLocationsFuture = ObservableFuture.value(it)),
      // Watch for changes in datacenter locations and update the value of observable future.
      _repository
          .watch(IPType.datacenter)
          .listen((it) => _dcLocationsFuture = ObservableFuture.value(it)),
      // Sets up periodic auto-refresh of location data based on the configured interval.
      // This ensures the app maintains up-to-date location information without user intervention.
      // Coming back to the app may just have refreshed the list, so a fresh one is left alone.
      Stream.periodic(_config.locationsRefreshInterval).listen((_) {
        if (_isStale(_query.ipType)) {
          refresh();
        }
      }),
    ];
  }

  final LocationsRepository _repository;
  final FilterService _filter;
  final LocationsService _locationsService;
  final Talker _logger;

  final RemoteConfigStore _config;
  final LocationsQueryStore _query;
  final LocaleStore _locale;
  final AuthSessionStore _authSessionStore;

  /// How old a list has to be for [refreshStale] to fetch it again.
  static const _minRefreshAge = Duration(minutes: 1);

  final DateTime Function() _clock;

  /// The last fetch started for each IP type; its result is the only one still wanted.
  final _lastFetch = <IPType, ({Future<VPNLocations> result, DateTime startedAt})>{};

  /// The refresh that waits for the fetch in flight to end.
  final _waiting = <IPType, Future<bool>>{};

  late final List<StreamSubscription<Object?>> _streamSubscriptions;

  /// Observable future for datacenter locations.
  @readonly
  late ObservableFuture<VPNLocations> _dcLocationsFuture;

  /// Observable future for residential locations.
  @readonly
  late ObservableFuture<VPNLocations> _residentialLocationsFuture;

  /// Computed observable for the active locations future based on the selected IP type.
  @computed
  ObservableFuture<VPNLocations> get locationsFuture => switch (_query.ipType) {
    IPType.datacenter => _dcLocationsFuture,
    _ => _residentialLocationsFuture,
  };

  /// Computed observable for the set of available countries across all locations.
  @computed
  Set<String> get countryCodes => {
    ...?_dcLocationsFuture.value?.allLocations
        .where((it) => it.isCountry)
        .map((it) => it.countryCode),
    ...?_residentialLocationsFuture.value?.allLocations
        .where((it) => it.isCountry)
        .map((it) => it.countryCode),
  };

  /// Computed observable for the list of locations, filtered based on the search keyword.
  @computed
  List<VPNLocation> get locations {
    final value = locationsFuture.value?.locations;
    if (value != null) {
      return _filter.filterLocations(
        value,
        keyword: _query.searchTrimmed,
        locale: _locale.currentLocale.languageCode.toLowerCase(),
        shouldSortList: true,
      );
    }
    return [];
  }

  /// Computed observable for the list of top locations, filtered based on the search keyword.
  @computed
  List<VPNLocation> get topLocations {
    final value = locationsFuture.value?.topLocations;
    if (value != null) {
      return _filter.filterLocations(
        value,
        keyword: _query.searchTrimmed,
        locale: _locale.currentLocale.languageCode.toLowerCase(),
        shouldSortList: true,
      );
    }
    return [];
  }

  /// Computed observable indicating whether the locations list is empty.
  /// Returns null if locations are still loading.
  @computed
  bool? get isEmpty => locationsFuture.value == null ? null : locations.isEmpty;

  /// Whether neither residential nor datacenter locations are available.
  ///
  /// True when both futures have settled (not pending) and each one either
  /// failed to load or returned an empty list. Used to show a connectivity
  /// error state and hide the connection tile on the home screen.
  @computed
  bool get hasNoServers {
    final dc = _dcLocationsFuture;
    final res = _residentialLocationsFuture;
    if (dc.status == FutureStatus.pending || res.status == FutureStatus.pending) {
      return false;
    }
    final dcUnavailable = dc.status == FutureStatus.rejected || (dc.value?.isEmpty ?? true);
    final resUnavailable = res.status == FutureStatus.rejected || (res.value?.isEmpty ?? true);
    return dcUnavailable && resUnavailable;
  }

  @computed
  List<IPType> get locationTypes => [
    if (_dcLocationsFuture.value?.isNotEmpty ?? false) IPType.datacenter,
    if (_residentialLocationsFuture.value?.isNotEmpty ?? false) IPType.residential,
  ];

  /// Fetches location data from the backend API for the specified IP type.
  /// It maps the raw API response to the internal `VPNLocations` model, persists it to the local database, and returns the data.
  /// If an error occurs during the fetch or mapping process, it logs the error and rethrows it.
  /// Even if error occurs, previously cached locations remain available for use. Database is only updated on successful fetch.
  Future<VPNLocations> _fetch(IPType ipType) {
    final result = _load(ipType);
    _lastFetch[ipType] = (result: result, startedAt: _clock());
    return result;
  }

  /// Whether a newer fetch replaced [result], e.g. one started by a sign-in while it ran.
  bool _isSuperseded(IPType ipType, Future<VPNLocations> result) =>
      !identical(_lastFetch[ipType]?.result, result);

  Future<VPNLocations> _load(IPType ipType) async {
    // Wait for AuthSessionStore.initStore() to finish reading the persisted
    // token from secure storage. Without this, the very first locations
    // request after launch races the storage read and goes out without an
    // Authorization header even when the user is authenticated, and the
    // backend responds with is_available=false for every location.
    await _authSessionStore.accessTokenFuture;
    return _repository.fetch(ipType);
  }

  /// Shows the result of a launch fetch that the cached list replaced while it ran.
  /// When it fails, the cached list stays.
  Future<void> _commitLaunchFetch(IPType ipType, Future<VPNLocations> fetch) async {
    final result = await fetch;
    if (!_isSuperseded(ipType, fetch)) {
      _commit(ipType, result);
    }
  }

  @action
  void _commit(IPType ipType, VPNLocations list) {
    switch (ipType) {
      case IPType.datacenter:
        _dcLocationsFuture = ObservableFuture.value(list);
        break;
      case IPType.residential:
        _residentialLocationsFuture = ObservableFuture.value(list);
        break;
      default:
        break;
    }
  }

  /// Refreshes location data from the backend for the specified IP type.
  /// If no IP type is provided, it refreshes the currently selected type.
  /// A fetch already in flight is awaited first so the two cannot interleave,
  /// and a new one is then issued — this never joins the in-flight request.
  /// Calls made while one waits share the new request.
  /// This method is useful for ensuring the app has the latest location data, either on-demand or via auto-refresh.
  ///
  /// Returns `true` when fresh data was fetched and committed, `false` when the
  /// fetch failed (cached locations are kept) — used to drive user feedback.
  Future<bool> refresh([IPType? ipType]) async {
    final type = ipType ?? _query.ipType;
    if (type == IPType.closest) {
      return false;
    }
    return _waiting[type] ??= _refresh(type);
  }

  @action
  Future<bool> _refresh(IPType ipType) async {
    Future<VPNLocations>? inFlight;
    do {
      inFlight = _lastFetch[ipType]?.result;
      try {
        await inFlight;
      } catch (_) {
        // Awaited only to keep fetches apart; a failed load is what this retries.
      }
    } while (!identical(inFlight, _lastFetch[ipType]?.result));
    unawaited(_waiting.remove(ipType));

    try {
      final fetch = _fetch(ipType);
      final result = await fetch;
      if (_isSuperseded(ipType, fetch)) {
        return true;
      }
      _commit(ipType, result);
      return true;
    } on ApiException catch (_) {
      // do nothing. previously cached locations remain available for use
      return false;
    } catch (e, stackTrace) {
      _logger.handle(e, stackTrace);
      return false;
    }
  }

  /// Refreshes the lists last asked for over a minute ago, for an app that comes
  /// back to the foreground. A failed refresh counts too, so that switching
  /// between apps cannot flood a backend in trouble.
  Future<void> refreshStale() => Future.wait([
    for (final ipType in const [IPType.datacenter, IPType.residential])
      if (_isStale(ipType)) refresh(ipType),
  ]);

  bool _isStale(IPType ipType) {
    final startedAt = _lastFetch[ipType]?.startedAt;
    // `abs`, as the device's clock may have been set back.
    return startedAt == null || _clock().difference(startedAt).abs() >= _minRefreshAge;
  }

  /// Refreshes all location data (both datacenter and residential) from the
  /// backend. When [invalidate] is true the existing futures are flipped to
  /// pending in the same MobX action so consumers observe a "loading" state
  /// instead of the stale cached values while the new requests are in flight
  /// — used after auth changes where the cached `isAvailable` flags are
  /// known to be wrong for the now-current user.
  ///
  /// Each type is settled independently: if one fetch fails the other's new
  /// value is still committed, and the failing side restores the previous
  /// future so consumers don't get stuck on a rejected/empty state.
  @action
  Future<void> refreshAll({bool invalidate = false}) async {
    if (!invalidate) {
      await Future.wait([refresh(IPType.datacenter), refresh(IPType.residential)]);
      return;
    }

    final previousDc = _dcLocationsFuture;
    final previousResidential = _residentialLocationsFuture;

    final dcFetch = _fetch(IPType.datacenter);
    final residentialFetch = _fetch(IPType.residential);
    _dcLocationsFuture = ObservableFuture(dcFetch);
    _residentialLocationsFuture = ObservableFuture(residentialFetch);

    await Future.wait([
      _settleInvalidatedFetch(
        IPType.datacenter,
        dcFetch,
        previousDc,
        (f) => _dcLocationsFuture = f,
      ),
      _settleInvalidatedFetch(
        IPType.residential,
        residentialFetch,
        previousResidential,
        (f) => _residentialLocationsFuture = f,
      ),
    ]);
  }

  Future<void> _settleInvalidatedFetch(
    IPType ipType,
    Future<VPNLocations> fetch,
    ObservableFuture<VPNLocations> previous,
    void Function(ObservableFuture<VPNLocations>) assign,
  ) async {
    var settled = previous;
    try {
      settled = ObservableFuture.value(await fetch);
    } on ApiException catch (_) {
      // The previous list stays.
    } catch (e, stackTrace) {
      _logger.handle(e, stackTrace);
    }
    if (!_isSuperseded(ipType, fetch)) {
      assign(settled);
    }
  }

  /// Finds a location by its ID, optionally filtering by country code and IP type.
  /// If no exact match is found, it attempts to find a country-level match.
  Future<VPNLocation?> findById(
    String id, {
    String? countryCode,
    IPType ipType = IPType.datacenter,
  }) async {
    if (ipType == IPType.closest) {
      return null;
    }

    final data = await switch (ipType) {
      IPType.datacenter => _dcLocationsFuture,
      IPType.residential => _residentialLocationsFuture,
      _ => throw Exception('Invalid IP type for findById'),
    };

    final locations = data.allLocationsFlattened;

    var match = locations.firstWhereOrNull((it) {
      if (countryCode != null) {
        return it.id == id && it.countryCode == countryCode;
      }
      return it.id == id;
    });

    // if no city is in our list, we try to find a country
    return match ??= locations.firstWhereOrNull(
      (it) => it.isCountry && it.countryCode == (countryCode ?? id),
    );
  }

  /// Finds the closest VPN location based on latency to the user's current region.
  /// It first determines the closest region by pinging known hosts, then selects a random location from the top countries in that region.
  Future<VPNLocation?> findClosest([IPType? type]) async {
    final [datacenter, residential] = await Future.wait([
      _dcLocationsFuture,
      _residentialLocationsFuture,
    ]);

    final locations = switch (type) {
      IPType.datacenter => datacenter.allLocations,
      IPType.residential => residential.allLocations,
      _ => {...datacenter.allLocations, ...residential.allLocations},
    };

    return _locationsService.closestLocation(locations.toList(), type: type);
  }

  VPNLocation? findParent(VPNLocation location) {
    if (location.isCountry) {
      return null;
    }

    final locations = switch (location.ipType) {
      IPType.datacenter => _dcLocationsFuture.value?.allLocations,
      IPType.residential => _residentialLocationsFuture.value?.allLocations,
      _ => null,
    };

    return locations?.firstWhereOrNull(
      (it) => it.isCountry && it.countryCode == location.countryCode,
    );
  }

  /// Inserts invalid locations into the current list of locations for testing purposes.
  /// This is useful for QA and development to simulate scenarios with unavailable or malformed locations.
  /// It adds one invalid country location to both datacenter and residential lists.
  @action
  void insertInvalidLocations() {
    final invalidResidential = _residentialLocationsFuture.value?.copyWith(
      locations: [
        Mocks.createInvalidCountry(ipType: IPType.residential),
        ...?_residentialLocationsFuture.value?.locations,
      ],
    );

    final invalidDatacenter = _dcLocationsFuture.value?.copyWith(
      locations: [
        Mocks.createInvalidCountry(ipType: IPType.datacenter),
        ...?_dcLocationsFuture.value?.locations.map((it) {
          if (it.isCountry && it.countryCode == 'US') {
            return it.copyWith(
              children: [
                Mocks.createInvalidCity(ipType: IPType.datacenter, countryCode: 'US'),
                ...?it.children,
              ],
            );
          }
          return it;
        }),
      ],
    );

    if (invalidResidential != null) {
      _residentialLocationsFuture = ObservableFuture.value(invalidResidential);
    }

    if (invalidDatacenter != null) {
      _dcLocationsFuture = ObservableFuture.value(invalidDatacenter);
    }
  }

  /// Clears all stored locations (both datacenter and residential) from the local database.
  /// This is primarily used for development purposes to reset cached data.
  @action
  Future<void> clear() => _repository.clear();

  /// Disposes of resources such as debouncers and stream subscriptions to prevent memory leaks.
  FutureOr<void> dispose() async {
    // Cancel all stream subscriptions
    await Future.wait(_streamSubscriptions.map((it) => it.cancel()));
  }
}
