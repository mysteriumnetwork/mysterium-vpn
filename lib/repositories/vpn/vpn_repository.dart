import 'package:flutter/services.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/models/models.dart';

abstract class VpnRepository {
  Future<void> setupTunnel();

  /// [dnsAddress] is the resolver the user selected, which the content
  /// blockers steer. Protocols whose server-issued config already carries it
  /// ignore the argument.
  Future<void> connect({required String config, String? dnsAddress});

  /// Moves the running tunnel to [config] without taking it down: true once the new server
  /// carries traffic, false where this protocol cannot. Throws when it was tried and failed,
  /// leaving the tunnel up and carrying nothing.
  Future<bool> switchServer({required String config, String? dnsAddress});
  Future<bool> disconnect();
  Future<bool> isTunnelConfigured();
  Stream<VpnConnectionStatus> statusStream();
  Future<VpnConnectionStatus> currentStatus();

  /// Live byte counters for the active tunnel, or null when unavailable.
  ///
  /// Throws [MissingPluginException] when the platform has no implementation at
  /// all, so a caller polling this can stop instead of retrying forever.
  Future<TunnelStats?> tunnelStatistics();
  Future<void> removeTunnelConfiguration();
  Future<void> init();
  Future<void> notifyApiVpnDisconnected();
  Future<void> rateConnection({
    required String ipType,
    required String country,
    required String? feedback,
    required String? reasons,
    required RateConnectionMode mode,
  });
  Future<VpnConfig> fetchVpnConfig({
    required String? countryOriginate,
    required String? country,
    required String? city,
    required String? ipType,
    required String? userIntent,
    required String? cluster,
    required bool? resetConnection,
    required String dnsAddress,
    String? targetIp,
  });
  Future<void> resetApp();
  Future<void> disconnectAllDevices();
  Future<void> udpBlockedCheck();
}
