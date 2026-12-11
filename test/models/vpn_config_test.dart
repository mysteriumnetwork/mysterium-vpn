import 'package:flutter_test/flutter_test.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:vpn_api/vpn_api.dart';

void main() {
  group('VpnConfig unique IP cooldown', () {
    test('fromWireguard carries unique_ips_ttl', () {
      final config = VpnConfig.fromWireguard(
        WireguardConnectResponse(id: 'id', wgConfig: 'wg', hash: 'hash', uniqueIpsTtl: 137),
      );
      expect(config.uniqueIpsTtl, 137);
    });

    test('fromOpenVpn carries unique_ips_ttl', () {
      final config = VpnConfig.fromOpenVpn(
        OpenVpnConnectResponse(id: 'id', ovpnConfig: 'ovpn', hash: 'hash', uniqueIpsTtl: 137),
      );
      expect(config.uniqueIpsTtl, 137);
    });

    test('fromVless carries unique_ips_ttl', () {
      final config = VpnConfig.fromVless(
        VlessConnectResponse(id: 'id', vlessUri: 'vless://x', hash: 'hash', uniqueIpsTtl: 137),
      );
      expect(config.uniqueIpsTtl, 137);
    });

    // A backend that predates the limit omits the field.
    test('is null when the backend sends no cooldown', () {
      final config = VpnConfig.fromWireguard(
        WireguardConnectResponse.fromJson(const {'id': 'id', 'wg_config': 'wg', 'hash': 'hash'}),
      );
      expect(config.uniqueIpsTtl, isNull);
    });
  });
}
