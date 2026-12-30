import 'package:mysterium_vpn/common/enums/protocol_type.dart';

/// What the picked apps do.
enum SplitTunnelMode {
  /// They skip the VPN, everything else uses it.
  exclude,

  /// They use the VPN, everything else skips it.
  include,
}

/// The systems with split tunneling, and what works there.
enum SplitTunnelPlatform {
  android(
    modes: [SplitTunnelMode.exclude],
    protocols: {ProtocolType.wireguard, ProtocolType.vless},
  ),
  windows(modes: SplitTunnelMode.values, protocols: {ProtocolType.wireguard, ProtocolType.vless}),

  /// Before Windows 11 24H2, which cannot tie an app to a connection.
  oldWindows(modes: [], protocols: {});

  const SplitTunnelPlatform({required this.modes, required this.protocols});

  final List<SplitTunnelMode> modes;
  final Set<ProtocolType> protocols;
}
