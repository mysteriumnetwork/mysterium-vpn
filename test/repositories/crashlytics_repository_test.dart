import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mysterium_vpn/repositories/repositories.dart';

import '../support/firebase_fakes.dart';

/// Reports Crashlytics' constants, as a device whose native plugin registered does.
class _RegisteredCrashlyticsApp extends MockFirebaseApp {
  @override
  Future<List<CoreInitializeResponse>> initializeCore() async {
    final [app] = await super.initializeCore();
    return [
      CoreInitializeResponse(
        name: app.name,
        options: app.options,
        pluginConstants: {
          'plugins.flutter.io/firebase_crashlytics': {'isCrashlyticsCollectionEnabled': true},
        },
      ),
    ];
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<String> crashlyticsCalls;
  late CrashlyticsRepository repository;

  setUp(() {
    crashlyticsCalls = fakePigeonHostApi(
      crashlyticsHostApi,
      ['log', 'recordError', 'setUserIdentifier', 'didCrashOnPreviousExecution'],
      replies: {'didCrashOnPreviousExecution': true},
    );
    repository = FirebaseCrashlyticsRepository();
  });

  group('before Firebase is initialized', () {
    setUp(resetFirebase);

    test('is unavailable, then checks once Firebase is up', () async {
      expect(repository.isAvailable, isFalse);

      await initFirebase(_RegisteredCrashlyticsApp());

      expect(repository.isAvailable, isTrue);
    });
  });

  // MockFirebaseApp reports no plugin constants, as an affected device does (flutterfire#19089).
  group('when Crashlytics is missing from the plugin constants', () {
    setUp(() => initFirebase(MockFirebaseApp()));

    test('is unavailable', () {
      expect(repository.isAvailable, isFalse);
    });

    test('log, recordError and setUserIdentifier do not call Crashlytics', () async {
      await repository.log('hello');
      await repository.recordError(Exception('boom'), null);
      await repository.setUserIdentifier('user-1');

      expect(crashlyticsCalls, isEmpty);
    });

    test('didCrashOnPreviousExecution is false without asking Crashlytics', () async {
      expect(await repository.didCrashOnPreviousExecution(), isFalse);
      expect(crashlyticsCalls, isEmpty);
    });
  });

  group('when Crashlytics is in the plugin constants', () {
    setUp(() => initFirebase(_RegisteredCrashlyticsApp()));

    test('is available', () {
      expect(repository.isAvailable, isTrue);
    });

    test('forwards log, recordError and setUserIdentifier to Crashlytics', () async {
      await repository.log('hello');
      await repository.recordError(Exception('boom'), StackTrace.current);
      await repository.setUserIdentifier('user-1');

      expect(crashlyticsCalls, ['log', 'recordError', 'setUserIdentifier']);
    });

    test('didCrashOnPreviousExecution returns what Crashlytics answers', () async {
      expect(await repository.didCrashOnPreviousExecution(), isTrue);
    });
  });
}
