import 'package:flutter/foundation.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/repositories/vpn/vpn_repository.dart';
import 'package:mysterium_vpn/services/api/api_service.dart';
import 'package:talker/talker.dart';

/// Bounds the disconnect notification, so a late one cannot outlive a quick
/// reconnect.
const _notifyWindow = Duration(seconds: 5);

/// The next connect waits on the notification, so it has to end regardless.
const _notifyBackstop = Duration(seconds: 6);

abstract class BaseVpnRepository implements VpnRepository {
  BaseVpnRepository({required this.logger, required this.apiService});

  final Talker logger;
  final ApiService apiService;

  Future<bool>? _tunnelCheck;

  /// Collapses concurrent [isTunnelConfigured] calls onto one. On Apple the
  /// check is a NetworkExtension preferences round-trip, and parallel ones go
  /// stale — which the plugin reports back as "tunnel not configured".
  @protected
  Future<bool> singleFlightTunnelCheck(Future<bool> Function() check) =>
      _tunnelCheck ??= check().whenComplete(() => _tunnelCheck = null);

  /// Whether a teardown request should still reach the platform.
  ///
  /// `connecting` counts: the native profile keeps starting on its own, so a
  /// switch or a revoked subscription that only stopped a `connected` tunnel
  /// left the old one coming up after the teardown was asked for.
  @protected
  bool stoppable(VpnConnectionStatus status) =>
      status == VpnConnectionStatus.connected || status == VpnConnectionStatus.connecting;

  @override
  Future<bool> switchServer({required String config, String? dnsAddress}) async => false;

  /// Notify the API that the user has disconnected from the VPN tunnel.
  ///
  /// Nothing waits on this, so it is bounded here: unbounded, it sat in the
  /// retry and domain-failover machinery for minutes after the user moved on.
  @override
  Future<void> notifyApiVpnDisconnected() async {
    try {
      // The request ends itself at the window; this is for one that does not.
      await apiService.disconnect(within: _notifyWindow).timeout(_notifyBackstop);
    } catch (e, stackTrace) {
      // Expected on a network still settling after the tunnel went down.
      logger.warning('Failed to notify the API of the disconnect', e, stackTrace);
    }
  }

  /// Check if UDP is blocked by making a request to the API.
  @override
  Future<void> udpBlockedCheck() async {
    await apiService.udpBlockedCheck();
    logger.info('UDP block check completed in less than 2sec and it is not blocked');
  }
}
