/// The apps a tunnel leaves out, as `WireguardRepository` and `VlessRepository` need them.
abstract interface class SplitTunnel {
  /// Packages for the next tunnel to leave out; empty when everything goes through it.
  Future<List<String>> excludedApps();

  /// Called when a tunnel that leaves [packages] out is about to come up.
  void onTunnelStart(List<String> packages);
}

const _key = 'ExcludedApplications';
final _interfaceHeader = RegExp(r'^[ \t]*\[Interface\][ \t]*\r?$', multiLine: true);
final _excludedLine = RegExp('^$_key = (.*)\$', multiLine: true);

/// [config] with [packages] left out of the tunnel. Only Android's WireGuard knows the key.
String withExcludedApps(String config, List<String> packages) => packages.isEmpty
    ? config
    : config.replaceFirstMapped(
        _interfaceHeader,
        (header) => '${header[0]}\n$_key = ${packages.join(', ')}',
      );

/// The packages [withExcludedApps] put into [config].
List<String> excludedAppsOf(String config) =>
    _excludedLine.firstMatch(config)?[1]?.split(', ') ?? const [];
