import 'package:flutter/services.dart';

/// An app the user can open from the launcher.
class InstalledApp {
  const InstalledApp({required this.packageName, required this.name});

  final String packageName;

  /// Display name in the device's language (e.g. "Gmail").
  final String name;
}

/// Android only: every call throws [MissingPluginException] elsewhere.
class InstalledApps {
  const InstalledApps();

  static const _channel = MethodChannel('network.mysterium/installed_apps');

  /// Launchable apps that can use the network, in no particular order. Leaves out this one and
  /// those that share their user ID with the system or another app.
  Future<List<InstalledApp>> launchable() async {
    final apps = await _channel.invokeListMethod<Map<Object?, Object?>>('launchable');
    return [
      for (final app in apps ?? const <Map<Object?, Object?>>[])
        InstalledApp(packageName: app['package']! as String, name: app['name']! as String),
    ];
  }

  /// The ones of [packageNames] that [launchable] would return.
  Future<List<String>> installed(List<String> packageNames) async =>
      await _channel.invokeListMethod<String>('installed', {'packages': packageNames}) ?? const [];

  /// The app's icon as a square PNG, [size] pixels wide; null if it is not installed.
  Future<Uint8List?> icon(String packageName, {required int size}) =>
      _channel.invokeMethod<Uint8List>('icon', {'package': packageName, 'size': size});
}
