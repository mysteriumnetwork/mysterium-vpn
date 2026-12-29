import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mysterium_vpn/common/enums/enums.dart';
import 'package:mysterium_vpn/common/utils/utils.dart';

IosDeviceInfo _iosInfo({bool onMac = false, bool onVision = false}) => IosDeviceInfo.fromMap({
  'name': 'iPhone',
  'systemName': 'iOS',
  'systemVersion': '18.0',
  'model': 'iPhone',
  'modelName': 'iPhone 15',
  'localizedModel': 'iPhone',
  'identifierForVendor': 'id',
  'freeDiskSize': 0,
  'totalDiskSize': 0,
  'isPhysicalDevice': true,
  'physicalRamSize': 0,
  'availableRamSize': 0,
  'isiOSAppOnMac': onMac,
  'isiOSAppOnVision': onVision,
  'utsname': <String, dynamic>{
    'sysname': 'Darwin',
    'nodename': 'node',
    'release': '24.0.0',
    'version': 'v',
    'machine': 'arm64',
  },
});

WindowsDeviceInfo _windowsInfo(int build) => WindowsDeviceInfo(
  computerName: 'PC',
  numberOfCores: 8,
  systemMemoryInMegabytes: 16384,
  userName: 'user',
  majorVersion: 10,
  minorVersion: 0,
  buildNumber: build,
  platformId: 2,
  csdVersion: '',
  servicePackMajor: 0,
  servicePackMinor: 0,
  suitMask: 0,
  productType: 1,
  reserved: 0,
  buildLab: '',
  buildLabEx: '',
  digitalProductId: Uint8List(0),
  displayVersion: '',
  editionId: '',
  installDate: DateTime(2026),
  productId: '',
  productName: '',
  registeredOwner: '',
  releaseId: '',
  deviceId: '',
);

void main() {
  group('splitTunnelPlatform', () {
    test('needs Windows 11 24H2 on a PC', () {
      expect(splitTunnelPlatform(_windowsInfo(19045)), SplitTunnelPlatform.oldWindows);
      expect(splitTunnelPlatform(_windowsInfo(22631)), SplitTunnelPlatform.oldWindows);
      expect(splitTunnelPlatform(_windowsInfo(26100)), SplitTunnelPlatform.windows);
    });

    test('is null on Apple devices', () {
      expect(splitTunnelPlatform(_iosInfo()), isNull);
    });
  });

  group('isIosAppOnOtherHost', () {
    test('is true for an iOS build running on an Apple Silicon Mac', () {
      expect(isIosAppOnOtherHost(_iosInfo(onMac: true)), isTrue);
    });

    test('is true for an iOS build running on Vision Pro', () {
      expect(isIosAppOnOtherHost(_iosInfo(onVision: true)), isTrue);
    });

    test('is false on a real iPhone', () {
      expect(isIosAppOnOtherHost(_iosInfo()), isFalse);
    });

    test('is false for a non-iOS device', () {
      expect(isIosAppOnOtherHost(BaseDeviceInfo(const {})), isFalse);
    });
  });
}
