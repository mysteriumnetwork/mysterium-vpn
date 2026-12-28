import 'dart:io';

import 'package:connectivity_plus_platform_interface/connectivity_plus_platform_interface.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mysterium_vpn/common/utils/utils.dart';

import '../../support/fake_connectivity.dart';

class _Interface extends Fake implements NetworkInterface {
  _Interface(this.name);

  @override
  final String name;
}

class _FailingConnectivity extends FakeConnectivity {
  @override
  Future<List<ConnectivityResult>> checkConnectivity() =>
      Future.error(PlatformException(code: 'error'));
}

void main() {
  Future<bool> online(List<String> interfaces, {bool isAndroid = true}) => isOnline(
    isAndroid: isAndroid,
    interfaces: () async => [for (final name in interfaces) _Interface(name)],
  );

  test('believes the system when it reports a network', () async {
    installFakeConnectivity();

    expect(await online(const []), isTrue);
    expect(await online(const [], isAndroid: false), isTrue);
  });

  test('goes ahead when the system cannot tell', () async {
    ConnectivityPlatform.instance = _FailingConnectivity();

    expect(await online(const []), isTrue);
  });

  group('when the system reports no network', () {
    setUp(() => installFakeConnectivity(results: const [ConnectivityResult.none]));

    test('a tunnel over another interface is online on Android', () async {
      expect(await online(['tun0', 'wlan0']), isTrue);
      expect(await online(['rmnet_data0', 'tun1']), isTrue);
    });

    test('a tunnel with nothing under it is offline', () async {
      expect(await online(['tun0']), isFalse);
    });

    test('is offline without a tunnel', () async {
      expect(await online(const []), isFalse);
      expect(await online(['wlan0', 'tunl0']), isFalse);
    });

    test('is offline on other platforms, whatever the interfaces', () async {
      expect(await online(['tun0', 'wlan0'], isAndroid: false), isFalse);
    });

    test('is offline when the interfaces cannot be listed', () async {
      expect(
        await isOnline(
          isAndroid: true,
          interfaces: () => Future.error(const SocketException('no')),
        ),
        isFalse,
      );
    });
  });
}
