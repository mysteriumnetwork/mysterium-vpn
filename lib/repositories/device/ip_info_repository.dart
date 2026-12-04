import 'package:flutter/services.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/repositories/settings/connection_settings_repository.dart';
import 'package:mysterium_vpn/repositories/vpn/vpn_repository.dart';
import 'package:mysterium_vpn/services/data/storage.dart';
import 'package:mysterium_vpn/services/services.dart';

/// Single source of truth for the user's real (untunnelled) IP info.
// ignore: one_member_abstracts
abstract class IpInfoRepository {
  /// The user's real IP info.
  ///
  /// While a tunnel is up the cached value is returned instead of a live
  /// lookup, which would report the exit node rather than the user.
  Future<IPInfo?> resolve();
}

/// [IpInfoRepository] backed by the external IP API, cached in
/// [SharedPreferenceService].
class RestIpInfoRepository implements IpInfoRepository {
  RestIpInfoRepository({
    required ExternalApiService api,
    required SharedPreferenceService preferences,
    required ConnectionSettingsRepository settings,
    required List<VpnRepository> tunnels,
  }) : _api = api,
       _preferences = preferences,
       _settings = settings,
       _tunnels = tunnels;

  /// Generous for a state read; it only exists so a plugin that hangs cannot hold the lookup.
  static const _statusTimeout = Duration(seconds: 2);

  final ExternalApiService _api;
  final SharedPreferenceService _preferences;
  final ConnectionSettingsRepository _settings;

  /// One per protocol: each plugin reports only its own tunnel.
  final List<VpnRepository> _tunnels;

  @override
  Future<IPInfo?> resolve() async {
    if (await _mayBeTunnelled()) {
      return _preferences.getIPInfo();
    }
    final info = await _api.getIPInfo();
    // A tunnel that came up meanwhile may have carried the lookup, which then describes the exit.
    if (await _mayBeTunnelled()) {
      return _preferences.getIPInfo();
    }
    // A lookup that found nothing keeps the last known value for a launch under a tunnel.
    if (info != null) {
      await _preferences.setIPInfo(info);
    }
    return info;
  }

  /// True unless every protocol confirms it is down.
  Future<bool> _mayBeTunnelled() async {
    // At a cold start a plugin reads as down until it has loaded a tunnel the last run left up.
    if (_settings.connectedAt() != null) {
      return true;
    }
    final confirmedDown = await Future.wait(_tunnels.map(_isConfirmedDown));
    return confirmedDown.contains(false);
  }

  Future<bool> _isConfirmedDown(VpnRepository tunnel) async {
    try {
      final status = await tunnel.currentStatus().timeout(_statusTimeout);
      return status == VpnConnectionStatus.disconnected || status == VpnConnectionStatus.unknown;
    } on MissingPluginException {
      // No plugin for this protocol on this platform, so no tunnel of its kind.
      return true;
    } catch (_) {
      // A status that failed or hung proves nothing: a live tunnel may be behind it.
      return false;
    }
  }
}
