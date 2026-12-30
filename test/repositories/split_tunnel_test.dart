import 'package:flutter_test/flutter_test.dart';
import 'package:mysterium_vpn/repositories/vpn/split_tunnel.dart';

const _config = '''
[Interface]
PrivateKey = %private_key%
Address = 10.0.0.2/32

[Peer]
PublicKey = pub
AllowedIPs = 0.0.0.0/0, ::/0
''';

void main() {
  test('leaves a config alone when nothing is excluded', () {
    expect(withExcludedApps(_config, const []), _config);
    expect(excludedAppsOf(_config), isEmpty);
  });

  test('puts the packages into the interface section, once', () {
    final config = withExcludedApps(_config, const ['com.a', 'com.b']);

    expect(config, startsWith('[Interface]\nExcludedApplications = com.a, com.b\nPrivateKey'));
    expect('ExcludedApplications'.allMatches(config), hasLength(1));
    expect(excludedAppsOf(config), ['com.a', 'com.b']);
  });

  test('keeps the rest of the config as it was', () {
    final config = withExcludedApps(_config, const ['com.a']);

    expect(config.replaceFirst('ExcludedApplications = com.a\n', ''), _config);
  });

  test('finds the section with Windows line ends and spaces around it', () {
    final config = withExcludedApps(' [Interface] \r\nPrivateKey = x\r\n', const ['com.a']);

    expect(config, ' [Interface] \r\nExcludedApplications = com.a\nPrivateKey = x\r\n');
    expect(excludedAppsOf(config), ['com.a']);
  });
}
