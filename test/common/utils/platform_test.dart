import 'dart:io';
import 'dart:typed_data';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter_test/flutter_test.dart';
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

void main() {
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

  group('deviceSummary', () {
    test('names the model and the system', () {
      expect(deviceSummary(_iosInfo()), 'iPhone 15, iOS 18.0');
    });

    test('leaves out the names of a computer and its user', () {
      final windows = WindowsDeviceInfo(
        computerName: 'ANNA-PC',
        userName: 'anna',
        registeredOwner: 'Anna',
        productName: 'Windows 10 Pro',
        buildNumber: 26100,
        numberOfCores: 8,
        systemMemoryInMegabytes: 16384,
        majorVersion: 10,
        minorVersion: 0,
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
        displayVersion: '24H2',
        editionId: 'Professional',
        installDate: DateTime(2026),
        productId: '',
        releaseId: '',
        deviceId: '',
      );

      expect(deviceSummary(windows), 'Windows 10 Pro, build 26100');
    });

    test('falls back to the system for an unknown device', () {
      expect(deviceSummary(BaseDeviceInfo(const {})), Platform.operatingSystem);
    });
  });
}
