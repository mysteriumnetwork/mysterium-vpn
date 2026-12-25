import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/firebase_core_platform_interface.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const analyticsHostApi =
    'dev.flutter.pigeon.firebase_analytics_platform_interface.FirebaseAnalyticsHostApi';
const crashlyticsHostApi =
    'dev.flutter.pigeon.firebase_crashlytics_platform_interface.FirebaseCrashlyticsHostApi';

/// Answers [methods] of a Pigeon host API with [replies] (null by default) and records the calls.
List<String> fakePigeonHostApi(
  String api,
  List<String> methods, {
  Map<String, Object?> replies = const {},
}) {
  final called = <String>[];
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  for (final method in methods) {
    messenger.setMockMessageHandler('$api.$method', (_) async {
      called.add(method);
      return const StandardMessageCodec().encodeMessage(<Object?>[replies[method]]);
    });
  }
  return called;
}

/// FlutterFire keeps its apps in statics; this forgets them, as on a fresh launch.
void resetFirebase() {
  MethodChannelFirebase.appInstances.clear();
  MethodChannelFirebase.isCoreInitialized = false;
}

/// Initializes Firebase against [host]. [MockFirebaseApp] reports no plugin constants.
Future<void> initFirebase(TestFirebaseCoreHostApi host) async {
  resetFirebase();
  TestFirebaseCoreHostApi.setUp(host);
  await Firebase.initializeApp();
}
