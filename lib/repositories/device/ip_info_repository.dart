import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/models/models.dart';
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
    required List<VpnRepository> tunnels,
  }) : _api = api,
       _preferences = preferences,
       _tunnels = tunnels;

  /// Generous for a state read; it only exists so a plugin that hangs cannot hold the lookup.
  static const _statusTimeout = Duration(seconds: 2);

  final ExternalApiService _api;
  final SharedPreferenceService _preferences;

  /// One per protocol: each plugin reports only its own tunnel.
  final List<VpnRepository> _tunnels;

  @override
  Future<IPInfo?> resolve() async {
    if (await _isConnectedToVPN()) {
      return _preferences.getIPInfo();
    }
    final info = await _api.getIPInfo();
    // A tunnel that came up meanwhile may have carried the lookup, which then describes the exit.
    if (await _isConnectedToVPN()) {
      return _preferences.getIPInfo();
    }
    // A lookup that found nothing keeps the last known value for a launch under a tunnel.
    if (info != null) {
      await _preferences.setIPInfo(info);
    }
    return info;
  }

  Future<bool> _isConnectedToVPN() async {
    final statuses = await Future.wait(_tunnels.map(_statusOf));
    return statuses.any(
      (status) =>
          status != VpnConnectionStatus.disconnected && status != VpnConnectionStatus.unknown,
    );
  }

  /// A protocol that cannot answer (no plugin here, not set up, hung) has no tunnel to report.
  Future<VpnConnectionStatus> _statusOf(VpnRepository tunnel) async {
    try {
      return await tunnel.currentStatus().timeout(_statusTimeout);
    } catch (_) {
      return VpnConnectionStatus.unknown;
    }
  }
}
