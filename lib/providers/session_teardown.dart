import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mysterium_vpn/providers/state_providers.dart';
import 'package:mysterium_vpn/stores/stores.dart';

final sessionTeardownPOD = Provider<SessionTeardown>(SessionTeardown.new);

/// Replaces the stores that hold the signed-out user's state.
class SessionTeardown {
  SessionTeardown(this._ref);

  final Ref _ref;

  Future<void> run() async {
    // Captured before the invalidations below dispose it. Only a store that
    // was already live needs rebuilding; creating one here on a signed-out cold
    // start would reach FirebaseMessaging before deferred init runs.
    final notifierStoreWasLive = _ref.exists(notifierRegistrationStorePOD);
    final vpnStoreWasLive = _ref.exists(vpnStorePOD);

    await _dispose(vpnStorePOD, (VpnStore s) => s.disposeStore());
    await _dispose(dnsStorePOD, (DNSStore s) => s.disposeStore());
    for (final provider in <Provider<Object>>[
      locationsStorePOD,
      subscriptionStorePOD,
      recentLocationsStorePOD,
      favoriteIpsStorePOD,
      termsConditionsStorePOD,
      ipRefreshCooldownStorePOD,
    ]) {
      if (_ref.exists(provider)) {
        _ref.invalidate(provider);
      }
    }
    // The Favorite tab is hidden when signed out; drop the selection so the
    // query store's `tab` keeps matching what the UI shows.
    if (_ref.exists(locationsQueryStorePOD)) {
      _ref.read(locationsQueryStorePOD).deselectFavoritesTab();
    }
    if (_ref.exists(refreshIPStorePOD)) {
      _ref.read(refreshIPStorePOD).disposeStore();
      _ref.invalidate(refreshIPStorePOD);
    }

    // SmartRefreshStore watches locations/subscription stores so it gets
    // auto-invalidated by the lines above. Nothing else reads it, so without
    // this explicit read the old instance stays disposed and its auth
    // reaction can't refresh locations on the next login.
    // NewsCenterRefreshStore is built only here, so it starts after the first logout.
    _ref
      ..read(smartRefreshStorePOD)
      ..read(newsCenterRefreshStorePOD);

    // Watches vpnStorePOD, so the dispose above invalidated it; re-read to
    // register a fresh lifecycle observer. Guarded because reading it rebuilds
    // the whole VpnStore graph, which a signed-out cold start never had.
    if (vpnStoreWasLive) {
      _ref.read(tunnelHealthStorePOD);
    }

    // NotifierRegistrationStore watches subscriptionStorePOD for its attribute
    // sync, so it is invalidated above too. Re-reading it rebuilds the instance
    // that finishes the owed device delete and registers the next user to sign
    // in; without it both wait for an app restart.
    if (notifierStoreWasLive) {
      _ref.read(notifierRegistrationStorePOD);
    }
  }

  Future<void> _dispose<T>(Provider<T> provider, Future<void> Function(T store) dispose) async {
    if (!_ref.exists(provider)) {
      return;
    }
    await dispose(_ref.read(provider));
    _ref.invalidate(provider);
  }
}
