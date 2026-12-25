import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobx/mobx.dart' hide when;
import 'package:mockito/mockito.dart';
import 'package:mysterium_vpn/env.dart';
import 'package:mysterium_vpn/stores/analytics/analytics_store.dart';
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

  // Read once writes have settled: the replay stream throws if a log lands mid-replay.
  Future<List<AnalyticsLogEntry>> crashlyticsReports() async {
    final logs = <AnalyticsLogEntry>[];
    final subscription = store.watchLogs().listen(logs.add);
    await pumpEventQueue();
    await subscription.cancel();
    return logs
        .where((log) => log.type == AnalyticsLogType.error && log.message.contains('Crashlytics'))
        .toList();
  }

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

  test('reports an unavailable Crashlytics once, not on every call', () async {
    when(crashlytics.isAvailable).thenReturn(false);
    await init();

    await store.logMessage('one');
    await store.logMessage('two');

    expect(await crashlyticsReports(), hasLength(1));
  });

  test('reports nothing when Crashlytics is available', () async {
    await init();

    expect(await crashlyticsReports(), isEmpty);
  });
}
