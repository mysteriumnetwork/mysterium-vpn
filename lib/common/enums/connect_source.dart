import 'package:mysterium_vpn/common/extensions/extensions.dart';

/// Where a connect started, sent to analytics as `connect_source`; a rename splits the metric.
enum ConnectSource {
  recents,

  /// The main list in the Locations tab.
  locationsList,
  specialtyServer,
  favoriteIps,

  /// A location picked on the map, connected from the card or by a double tap.
  map,

  /// A connect button with nothing picked on the map.
  connectButton,

  /// A reconnect offered by a banner or by the reset-app message.
  banner,
  ipRefresh,

  /// The reconnect after the UDP-blocked dialog switched the protocol.
  protocolSwitch;

  String get formattedName => name.toSnakeCase;
}
