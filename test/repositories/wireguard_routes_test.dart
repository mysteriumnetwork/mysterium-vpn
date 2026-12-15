import 'package:flutter_test/flutter_test.dart';
import 'package:mysterium_vpn/repositories/vpn/wireguard_routes.dart';

import '../support/wireguard_configs.dart';

const _gatewayA = '203.0.113.10';
const _gatewayB = '198.51.100.7';

void main() {
  group('routesMatchApartFromGateways', () {
    test('match between two gateways that each leave themselves out', () {
      expect(
        routesMatchApartFromGateways(gatewayConfig(_gatewayA), gatewayConfig(_gatewayB)),
        isTrue,
      );
    });

    test('match however the addresses are written', () {
      final running = wireguardConfig(
        endpoint: '$_gatewayA:51820',
        allowedIps: '10.0.0.0/8, 10.0.0.1, ::/0',
      );
      const next =
          '''
[peer]
allowedips=10.1.2.3/9,10.128.0.0/9  # the same /8
AllowedIPs = 10.0.0.1/32, ::/1, 8000::/1
Endpoint = $_gatewayB:51820
''';

      expect(routesMatchApartFromGateways(running, next), isTrue);
    });

    test('match when neither config leaves its gateway out', () {
      final everything = '${allIPv4Except(testBalancers)}, ::/1, 8000::/1';

      expect(
        routesMatchApartFromGateways(
          wireguardConfig(endpoint: '$_gatewayA:51820', allowedIps: everything),
          wireguardConfig(endpoint: '$_gatewayB:51820', allowedIps: everything),
        ),
        isTrue,
      );
    });

    test('match between IPv6 gateways that each leave themselves out', () {
      expect(
        routesMatchApartFromGateways(
          wireguardConfig(
            endpoint: '[2001:db8::2]:51820',
            allowedIps: '2001:db8::/127, 2001:db8::3/128',
          ),
          wireguardConfig(
            endpoint: '[2001:db8::3]:51820',
            allowedIps: '2001:db8::/127, 2001:db8::2/128',
          ),
        ),
        isTrue,
      );
    });

    test('differ when the backend leaves out another address', () {
      expect(
        routesMatchApartFromGateways(
          gatewayConfig(_gatewayA),
          gatewayConfig(_gatewayB, leftOut: [...testBalancers, '192.0.2.3']),
        ),
        isFalse,
      );
    });

    test('differ when an address is no longer left out', () {
      expect(
        routesMatchApartFromGateways(
          gatewayConfig(_gatewayA),
          gatewayConfig(_gatewayB, leftOut: [testBalancers.first]),
        ),
        isFalse,
      );
    });

    test('differ in IPv6', () {
      final next = gatewayConfig(_gatewayB).replaceFirst(', 8000::/1', '');

      expect(routesMatchApartFromGateways(gatewayConfig(_gatewayA), next), isFalse);
    });

    test('keep IPv4 and IPv6 apart', () {
      expect(
        routesMatchApartFromGateways(
          wireguardConfig(endpoint: '$_gatewayA:51820', allowedIps: '0.0.0.0/0'),
          wireguardConfig(endpoint: '$_gatewayB:51820', allowedIps: '::/96'),
        ),
        isFalse,
      );
    });

    test('cannot compare with a gateway given by name', () {
      final running = gatewayConfig(_gatewayA);
      final named = running.replaceFirst('$_gatewayA:51820', 'gw.example.net:51820');

      expect(routesMatchApartFromGateways(running, named), isFalse);
    });

    test('cannot compare an address it cannot read', () {
      final running = gatewayConfig(_gatewayA);
      for (final unreadable in ['10.0.0.0/33', 'gateway/8', '10.0.0.0/x', '300.0.0.1', '']) {
        final next = running.replaceFirst(', ::/1', ', $unreadable, ::/1');

        expect(routesMatchApartFromGateways(running, next), isFalse, reason: unreadable);
      }
    });
  });
}
