import 'package:flutter/services.dart';

class WindowManager {
  static const MethodChannel _channel = MethodChannel('window_manager');

  static Future<void> setClickThrough(bool enabled) async {
    try {
      await _channel.invokeMethod('setClickThrough', enabled);
    } on PlatformException catch (e) {
      print("Failed to set click through: ${e.message}");
    }
  }

  static Future<void> setFullscreen(bool enabled) async {
    try {
      print("DEBUG: Calling setFullscreen method");
      await _channel.invokeMethod('setFullScreen', enabled);
    } on PlatformException catch (e) {
      print("Failed to set fullscreen: ${e.message}");
    }
  }

  static Future<void> setAlwaysOnTop(bool enabled) async {
    try {
      await _channel.invokeMethod('setAlwaysOnTop', enabled);
    } on PlatformException catch (e) {
      print("Failed to set always on top: ${e.message}");
    }
  }

  static Future<Offset?> getMousePosition(bool enabled) async {
    try {
      final result = await _channel.invokeMethod('getMousePosition', enabled);
      if (result != null && result is Map) {
        return Offset(
          (result['x'] as num).toDouble(),
          (result['y'] as num).toDouble(),
        );
      }
    } on PlatformException catch (e) {
      print("Failed to get mouse position: ${e.message}");
    }
    return null;
  }
}
