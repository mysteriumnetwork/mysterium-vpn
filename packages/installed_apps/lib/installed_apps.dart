import 'dart:io';

import 'package:flutter/services.dart';
import 'package:installed_apps/src/installed_app.dart';
import 'package:installed_apps/src/windows_installed_apps.dart';

export 'package:installed_apps/src/installed_app.dart';
export 'package:installed_apps/src/windows_installed_apps.dart' show UnsuitableProgram;

/// Android and Windows only: [list], [programs] and [icon] throw [MissingPluginException] elsewhere.
class InstalledApps {
  const InstalledApps();

  static const _channel = MethodChannel('network.mysterium/installed_apps');
  static const _windows = WindowsInstalledApps();

  /// The apps to pick from, in no particular order and without this one.
  ///
  /// On Android those that can be launched and can use the network, except the ones that share
  /// their user ID with the system or another app. On Windows those of the Start menu and, of
  /// [picked], the programs that were picked by hand.
  Future<List<InstalledApp>> list({Iterable<String> picked = const []}) async {
    if (Platform.isWindows) {
      return _windows.list(picked.toList());
    }
    final apps = await _channel.invokeListMethod<Map<Object?, Object?>>('launchable');
    return [
      for (final app in apps ?? const <Map<Object?, Object?>>[])
        InstalledApp(id: app['package']! as String, name: app['name']! as String),
    ];
  }

  /// What a tunnel knows each of [ids] by now, without those that [list] would not return.
  Future<Map<String, List<String>>> programs(Iterable<String> ids) async {
    if (Platform.isWindows) {
      final wanted = ids.toSet();
      return {
        for (final app in await _windows.list(wanted.toList()))
          if (wanted.contains(app.id)) app.id: app.programs,
      };
    }
    final installed = await _channel.invokeListMethod<String>('installed', {
      'packages': ids.toList(),
    });
    return {
      for (final id in installed ?? const <String>[]) id: [id],
    };
  }

  /// The app's icon as a square image file, [size] pixels wide; null if it is not installed.
  Future<Uint8List?> icon(InstalledApp app, {required int size}) => Platform.isWindows
      ? _windows.icon(app, size)
      : _channel.invokeMethod<Uint8List>('icon', {'package': app.id, 'size': size});

  /// Windows only: the app that the user picks from a file dialog, null for none. One of [picked]
  /// keeps its ID.
  ///
  /// Throws [UnsuitableProgram] if a tunnel cannot tell it apart.
  Future<InstalledApp?> pickProgram({Iterable<String> picked = const []}) =>
      _windows.pick(picked.toList());

  /// Windows only: what has to go along with apps that alone use a VPN. This app, which shows
  /// where the VPN comes out, and the browser engine that apps share.
  List<String> get companions => Platform.isWindows ? _windows.companions : const [];
}
