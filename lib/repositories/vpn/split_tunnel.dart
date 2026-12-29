import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/models/models.dart';

/// Which apps a tunnel is for, as `WireguardRepository` and `VlessRepository` need it.
abstract interface class SplitTunnel {
  /// For the next tunnel over [protocol].
  Future<AppSplit> split(ProtocolType protocol);

  /// Called when a tunnel with [split] is about to come up.
  void onTunnelStart(AppSplit split);
}

final _interfaceHeader = RegExp(r'^[ \t]*\[Interface\][ \t]*\r?$', multiLine: true);

/// A WireGuard [config] with [split] in it. Only the tunnels of Android and Windows know the keys.
String withAppSplit(String config, AppSplit split) {
  if (split.apps.isEmpty) {
    return config;
  }
  final key = switch (split.mode) {
    SplitTunnelMode.exclude => 'ExcludedApplications',
    SplitTunnelMode.include => 'IncludedApplications',
  };
  // Leaves package names as they are. A path can have a comma, a # or letters beyond ASCII.
  final apps = split.apps.map(Uri.encodeComponent).join(', ');
  return config.replaceFirstMapped(_interfaceHeader, (header) => '${header[0]}\n$key = $apps');
}
