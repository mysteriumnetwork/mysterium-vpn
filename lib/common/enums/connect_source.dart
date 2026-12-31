import 'package:mysterium_vpn/common/extensions/extensions.dart';

/// Where a connect started, sent to analytics as `connect_source`.
/// Renaming a value splits its metric from the history.
enum ConnectSource {
  /// The recent locations row.
  recents,

  /// The main list in the Locations tab.
  locationsList,

  /// The specialty server picker.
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

  String get analyticsName => name.toSnakeCase;
}
