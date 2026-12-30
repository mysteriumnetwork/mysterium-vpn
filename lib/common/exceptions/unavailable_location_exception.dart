import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/models/models.dart';

class UnavailableLocationException implements Exception {
  const UnavailableLocationException(this.location, {this.reason = UnavailableReason.location});

  final VPNLocation location;
  final UnavailableReason reason;

  @override
  String toString() => 'UnavailableLocationException(location: ${location.id})';
}
