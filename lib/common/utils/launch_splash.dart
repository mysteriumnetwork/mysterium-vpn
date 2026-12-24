import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

const _channel = MethodChannel('mysterium/launch_splash');

/// Removes the macOS launch logo (MainFlutterWindow.swift) once the first frame is on screen.
Future<void> removeLaunchSplash() async {
  if (!Platform.isMacOS) {
    return;
  }
  await WidgetsBinding.instance.waitUntilFirstFrameRasterized;
  await _channel.invokeMethod<void>('remove');
}
