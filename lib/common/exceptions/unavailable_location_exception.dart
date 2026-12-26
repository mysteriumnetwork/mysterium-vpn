import 'package:mysterium_vpn/models/models.dart';

class UnavailableLocationException implements Exception {
  const UnavailableLocationException(this.location, {this.targetIp});

  final VPNLocation location;

  /// The favorite IP that was asked for; that IP is gone, not the location.
  final String? targetIp;

  @override
  String toString() => 'UnavailableLocationException(location: ${location.id})';
}
