import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

/// Controls the Android Foreground Service from Flutter
class ForegroundService {
  static const MethodChannel _channel =
      MethodChannel('com.example.my_app/foreground');

  static Future<void> start() async {
    try {
      await _channel.invokeMethod('startService');
      debugPrint('[CAMS] Foreground service started');
    } catch (e) {
      debugPrint('[CAMS] Failed to start foreground service: $e');
    }
  }

  static Future<void> stop() async {
    try {
      await _channel.invokeMethod('stopService');
      debugPrint('[CAMS] Foreground service stopped');
    } catch (e) {
      debugPrint('[CAMS] Failed to stop foreground service: $e');
    }
  }
}