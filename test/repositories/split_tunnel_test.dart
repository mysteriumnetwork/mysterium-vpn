import 'package:flutter_test/flutter_test.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/models/models.dart';
import 'package:mysterium_vpn/repositories/vpn/split_tunnel.dart';

const _config = '''
[Interface]
PrivateKey = %private_key%
Address = 10.0.0.2/32

[Peer]
PublicKey = pub
AllowedIPs = 0.0.0.0/0, ::/0
''';

AppSplit _exclude(List<String> apps) => AppSplit(mode: SplitTunnelMode.exclude, apps: apps);

void main() {
  test('leaves a config alone without a split', () {
    expect(withAppSplit(_config, AppSplit.none), _config);
  });

  test('puts the apps into the interface section, once', () {
    final config = withAppSplit(_config, _exclude(['com.a', 'com.b_1']));

    expect(config, startsWith('[Interface]\nExcludedApplications = com.a, com.b_1\nPrivateKey'));
    expect('ExcludedApplications'.allMatches(config), hasLength(1));
  });

  test('has another key for apps that alone use the tunnel', () {
    const split = AppSplit(mode: SplitTunnelMode.include, apps: ['com.a']);

    expect(
      withAppSplit(_config, split),
      startsWith('[Interface]\nIncludedApplications = com.a\nPrivateKey'),
    );
  });

  test('keeps the rest of the config as it was', () {
    final config = withAppSplit(_config, _exclude(['com.a']));

    expect(config.replaceFirst('ExcludedApplications = com.a\n', ''), _config);
  });

  test('finds the section with Windows line ends and spaces around it', () {
    final config = withAppSplit(' [Interface] \r\nPrivateKey = x\r\n', _exclude(['com.a']));

    expect(config, ' [Interface] \r\nExcludedApplications = com.a\nPrivateKey = x\r\n');
  });

  // The service of Windows takes a comma for the end of a path and a # for that of the line.
  test('encodes what means something in a config, and all beyond ASCII', () {
    const path = r'C:\Größe, #1 100%\*';
    final line = withAppSplit(_config, _exclude([path])).split('\n')[1];

    expect(line, 'ExcludedApplications = C%3A%5CGr%C3%B6%C3%9Fe%2C%20%231%20100%25%5C*');
    expect(Uri.decodeComponent(line.split(' = ').last), path);
  });

  test('a split without apps is none, whatever its mode', () {
    expect(AppSplit.of(SplitTunnelMode.include, const []), AppSplit.none);
    expect(AppSplit.of(SplitTunnelMode.include, const ['com.a']).mode, SplitTunnelMode.include);
  });
}
