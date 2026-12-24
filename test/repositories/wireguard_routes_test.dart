import 'package:flutter_test/flutter_test.dart';
import 'package:mysterium_vpn/repositories/vpn/wireguard_routes.dart';

import '../support/wireguard_configs.dart';

void main() {
  group('routesMatchApartFromGateways', () {
    test('match between two gateways that each leave themselves out', () {
      expect(
        routesMatchApartFromGateways(gatewayConfig(testGatewayA), gatewayConfig(testGatewayB)),
        isTrue,
      );
    });

    test('match however the addresses are written', () {
      final running = wireguardConfig(
        endpoint: '$testGatewayA:51820',
        allowedIps: '10.0.0.0/8, 10.0.0.1, ::/0',
      );
      const next =
          '''
[peer]
allowedips=10.1.2.3/9,10.128.0.0/9  # the same /8
AllowedIPs = 10.0.0.1/32, ::/1, 8000::/1
Endpoint = $testGatewayB:51820
''';

      expect(routesMatchApartFromGateways(running, next), isTrue);
    });

    test('match when neither config leaves its gateway out', () {
      final everything = '${allIPv4Except(testBalancers)}, ::/1, 8000::/1';

      expect(
        routesMatchApartFromGateways(
          wireguardConfig(endpoint: '$testGatewayA:51820', allowedIps: everything),
          wireguardConfig(endpoint: '$testGatewayB:51820', allowedIps: everything),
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
          gatewayConfig(testGatewayA),
          gatewayConfig(testGatewayB, leftOut: [...testBalancers, '192.0.2.3']),
        ),
        isFalse,
      );
    });

    test('differ when an address is no longer left out', () {
      expect(
        routesMatchApartFromGateways(
          gatewayConfig(testGatewayA),
          gatewayConfig(testGatewayB, leftOut: [testBalancers.first]),
        ),
        isFalse,
      );
    });

    test('differ in IPv6', () {
      final next = gatewayConfig(testGatewayB).replaceFirst(', 8000::/1', '');

      expect(routesMatchApartFromGateways(gatewayConfig(testGatewayA), next), isFalse);
    });

    test('keep IPv4 and IPv6 apart', () {
      expect(
        routesMatchApartFromGateways(
          wireguardConfig(endpoint: '$testGatewayA:51820', allowedIps: '0.0.0.0/0'),
          wireguardConfig(endpoint: '$testGatewayB:51820', allowedIps: '::/96'),
        ),
        isFalse,
      );
    });

    test('cannot compare with a gateway given by name', () {
      final running = gatewayConfig(testGatewayA);
      final named = running.replaceFirst('$testGatewayA:51820', 'gw.example.net:51820');

      expect(routesMatchApartFromGateways(running, named), isFalse);
    });

    test('cannot compare an address it cannot read', () {
      final running = gatewayConfig(testGatewayA);
      for (final unreadable in ['10.0.0.0/33', 'gateway/8', '10.0.0.0/x', '300.0.0.1', '']) {
        final next = running.replaceFirst(', ::/1', ', $unreadable, ::/1');

        expect(routesMatchApartFromGateways(running, next), isFalse, reason: unreadable);
      }
    });
  });

  group('interfacesMatch', () {
    test('match when only the peer differs', () {
      expect(interfacesMatch(gatewayConfig(testGatewayA), gatewayConfig(testGatewayB)), isTrue);
    });

    test('match however the settings are written', () {
      final running = gatewayConfig(testGatewayA);
      final next = running
          .replaceFirst('Address = 10.181.0.2, fe80', 'address=10.181.0.2 ,fe80')
          .replaceFirst('DNS = 1.1.1.1', 'DNS = 1.1.1.1 # resolver');

      expect(interfacesMatch(running, next), isTrue);
    });

    test('differ in the resolver', () {
      expect(
        interfacesMatch(
          gatewayConfig(testGatewayA),
          gatewayConfig(testGatewayB, dns: '192.0.2.53'),
        ),
        isFalse,
      );
    });

    test('differ in the address', () {
      final running = gatewayConfig(testGatewayA);

      expect(interfacesMatch(running, running.replaceFirst('10.181.0.2', '10.181.0.3')), isFalse);
    });

    test('differ in the first line of a setting given twice', () {
      final running = gatewayConfig(testGatewayA)
          .replaceFirst('DNS = 1.1.1.1\n', 'DNS = 1.1.1.1\nAddress = 10.182.0.2\n');
      final next = running.replaceFirst('10.181.0.2', '10.181.0.3');

      expect(interfacesMatch(running, next), isFalse);
    });

    test('differ in a setting only one of them has', () {
      final running = gatewayConfig(testGatewayA);
      final next = running.replaceFirst('DNS = 1.1.1.1\n', 'DNS = 1.1.1.1\nMTU = 1280\n');

      expect(interfacesMatch(running, next), isFalse);
      expect(interfacesMatch(next, running), isFalse);
    });
  });
}
