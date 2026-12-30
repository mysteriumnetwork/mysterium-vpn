import 'package:flutter/services.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/models/models.dart';

abstract class VpnRepository {
  Future<void> setupTunnel();

  /// [dnsAddress] is the resolver the user selected, which the content
  /// blockers steer. Protocols whose server-issued config already carries it
  /// ignore the argument.
  ///
  /// [excludedApps] are the packages the tunnel leaves out. Only VLESS takes them:
  /// a WireGuard config names its own, and OpenVPN leaves none out.
  Future<void> connect({
    required String config,
    String? dnsAddress,
    List<String> excludedApps = const [],
  });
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
  Future<void> udpBlockedCheck();
}
