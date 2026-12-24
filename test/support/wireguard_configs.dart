/// Documentation addresses standing in for the backend's load balancers and gateways.
const testBalancers = ['192.0.2.1', '192.0.2.2'];
const testGatewayA = '203.0.113.10';
const testGatewayB = '198.51.100.7';
const testGatewayC = '192.0.2.200';

int _ipv4(String dotted) =>
    dotted.split('.').fold(0, (value, part) => value * 256 + int.parse(part));

String _dotted(int value) => [24, 16, 8, 0].map((shift) => (value >> shift) & 0xff).join('.');

/// All of IPv4 but [left], split into CIDRs as the backend does.
String allIPv4Except(List<String> left) {
  final out = left.map(_ipv4).toList();
  final cidrs = <String>[];
  void split(int first, int prefix) {
    final size = 1 << (32 - prefix);
    if (!out.any((address) => address >= first && address < first + size)) {
      cidrs.add('${_dotted(first)}/$prefix');
    } else if (prefix < 32) {
      split(first, prefix + 1);
      split(first + size ~/ 2, prefix + 1);
    }
  }

  split(0, 0);
  return cidrs.join(', ');
}

String wireguardConfig({
  required String endpoint,
  required String allowedIps,
  String dns = '1.1.1.1',
}) =>
    '''
[Interface]
PrivateKey = %private_key%
Address = 10.181.0.2, fe80::1234:5678:90ab:cdef/128
DNS = $dns

[Peer]
PublicKey = xTIBA5rboUvnH4htodjb6e697QjLERt1NAB4mZqp8Dg=
AllowedIPs = $allowedIps
Endpoint = $endpoint
PersistentKeepalive = 25
''';

/// A config as the backend builds it: everything but [leftOut] and the gateway itself.
String gatewayConfig(
  String gateway, {
  List<String> leftOut = testBalancers,
  String dns = '1.1.1.1',
}) => wireguardConfig(
  endpoint: '$gateway:51820',
  dns: dns,
  allowedIps: '${allIPv4Except([...leftOut, gateway])}, ::/1, 8000::/1',
);
