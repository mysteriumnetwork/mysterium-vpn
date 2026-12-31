import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobx/mobx.dart' hide when;
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/env.dart';
import 'package:mysterium_vpn/stores/analytics/analytics_store_firebase.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../support/firebase_fakes.dart';
import '../support/mocks.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockCrashlyticsRepository crashlytics;
  late AnalyticsStoreFirebase store;

  setUpAll(() async {
    PackageInfo.setMockInitialValues(
      appName: 'mysterium_vpn',
      packageName: 'com.mysteriumvpn.test',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
    await Env.init();
    await initFirebase(MockFirebaseApp());
  });

  setUp(() {
    fakePigeonHostApi(analyticsHostApi, [
      'logEvent',
      'setUserId',
      'setUserProperty',
      'setConsent',
      'setAnalyticsCollectionEnabled',
    ]);
    crashlytics = MockCrashlyticsRepository();
    when(crashlytics.isAvailable).thenReturn(true);
    final deviceIDStore = MockDeviceIDStore();
    when(deviceIDStore.deviceIdFuture).thenAnswer((_) => ObservableFuture.value('device-1'));
    store = AnalyticsStoreFirebase(deviceIDStore: deviceIDStore, crashlytics: crashlytics);
  });

  Future<void> init() async {
    await store.init();
    await pumpEventQueue();
  }

  Future<void> recordedStateError() => crashlytics.recordError(
    argThat(isA<StateError>()),
    any,
    reason: anyNamed('reason'),
    printDetails: anyNamed('printDetails'),
    fatal: anyNamed('fatal'),
  );

  test('forwards log messages to Crashlytics', () async {
    await init();

    await store.logMessage('hello');

    verify(crashlytics.log('hello'));
  });

  test('forwards errors to Crashlytics', () async {
    await init();
    final error = Exception('boom');

    await store.logError(err: error, reason: 'why');

    verify(
      crashlytics.recordError(
        error,
        null,
        reason: 'why',
        printDetails: anyNamed('printDetails'),
        fatal: anyNamed('fatal'),
      ),
    );
  });

  test('forwards the user id to Crashlytics', () async {
    await init();

    await store.setUserId('user-1');

    verify(crashlytics.setUserIdentifier('user-1'));
  });

  test('clears the email that earlier versions left on the device', () async {
    final properties = <Object?>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMessageHandler(
      '$analyticsHostApi.setUserProperty',
      (message) async {
        properties.add(const StandardMessageCodec().decodeMessage(message));
        return const StandardMessageCodec().encodeMessage(<Object?>[null]);
      },
    );

    await init();

    expect(properties, contains(equals(['email', null])));
  });

  test('reports an unavailable Crashlytics once on init', () async {
    when(crashlytics.isAvailable).thenReturn(false);

    await init();

    verify(recordedStateError()).called(1);
  });

  test('reports nothing when Crashlytics is available', () async {
    await init();

    verifyNever(recordedStateError());
  });
}
