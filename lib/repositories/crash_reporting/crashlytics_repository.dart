import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';

/// The Crashlytics calls the app makes. Each is a no-op while [isAvailable] is false.
abstract class CrashlyticsRepository {
  /// False until Firebase is up, and for the session if Crashlytics' native plugin did not register.
  bool get isAvailable;

  Future<void> log(String message);

  Future<void> recordError(
    Object error,
    StackTrace? stack, {
    Object? reason,
    bool printDetails = false,
    bool fatal = false,
  });

  Future<void> setUserIdentifier(String id);

  /// Best effort: false when unavailable or when the check fails.
  Future<bool> didCrashOnPreviousExecution();
}

/// [CrashlyticsRepository] backed by [FirebaseCrashlytics].
class FirebaseCrashlyticsRepository implements CrashlyticsRepository {
  // Lazy: FirebaseCrashlytics.instance throws before Firebase is initialized.
  late final FirebaseCrashlytics _crashlytics = FirebaseCrashlytics.instance;

  bool? _available;

  @override
  bool get isAvailable {
    if (_available case final available?) {
      return available;
    }
    if (Firebase.apps.isEmpty) {
      return false;
    }
    // Missing when the native plugin dropped out of Firebase's registry (flutterfire#19089).
    return _available = _crashlytics.pluginConstants['isCrashlyticsCollectionEnabled'] is bool;
  }

  @override
  Future<void> log(String message) async {
    if (isAvailable) {
      await _crashlytics.log(message);
    }
  }

  @override
  Future<void> recordError(
    Object error,
    StackTrace? stack, {
    Object? reason,
    bool printDetails = false,
    bool fatal = false,
  }) async {
    if (isAvailable) {
      await _crashlytics.recordError(
        error,
        stack,
        reason: reason,
        printDetails: printDetails,
        fatal: fatal,
      );
    }
  }

  @override
  Future<void> setUserIdentifier(String id) async {
    if (isAvailable) {
      await _crashlytics.setUserIdentifier(id);
    }
  }

  @override
  Future<bool> didCrashOnPreviousExecution() async {
    if (!isAvailable) {
      return false;
    }
    try {
      return await _crashlytics.didCrashOnPreviousExecution();
    } catch (_) {
      return false;
    }
  }
}
