import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/app_constants.dart';

class AudioService {
  static final AudioService _instance = AudioService._internal();
  factory AudioService() => _instance;
  AudioService._internal();
  static AudioService get instance => _instance;

  final AudioPlayer _player = AudioPlayer();
  static const MethodChannel _channel =
      MethodChannel('com.example.my_app/sound_picker');

  // ── Play Sounds ───────────────────────────────────────────────────

  Future<void> playCriticalAlarm() async {
      if (!(await _isSoundEnabled())) {
        debugPrint('[CAMS] Sound disabled');
        return;
      }
      try {
        final String? customUri = await _getCriticalSoundUri();
        debugPrint('[CAMS] Critical URI from prefs: $customUri');

        if (customUri != null) {
          debugPrint('[CAMS] Calling native playSound: $customUri');
          await _channel.invokeMethod('playSound', {'uri': customUri});
          debugPrint('[CAMS] Native playSound done');
          return;
        }

        debugPrint('[CAMS] No custom URI — playing default asset');
        await _player.stop();
        await _player.setVolume(1.0);
        await _player.setReleaseMode(ReleaseMode.loop);
        await _player.play(AssetSource(AppConstants.audioCritical));
      } catch (e) {
        debugPrint('[CAMS] Audio error: $e');
        try {
          await _player.play(AssetSource(AppConstants.audioCritical));
        } catch (e2) {
          debugPrint('[CAMS] Asset fallback failed: $e2');
        }
      }
    }

    Future<void> playWarningBeep() async {
      if (!(await _isSoundEnabled())) {
        debugPrint('[CAMS] Sound disabled');
        return;
      }
      
          try {
    final String? customUri = await _getWarningSoundUri();
  
    if (customUri != null) {
      debugPrint('[CAMS] Playing warning via native: $customUri');
                await _channel.invokeMethod('playSound', {'uri': customUri});
      return;
    }

      // Fall back to asset sound
      debugPrint('[CAMS] Playing default warning asset');
      await _player.stop();
      await _player.setVolume(0.7);
      await _player.setReleaseMode(ReleaseMode.loop);
      await _player.play(AssetSource(AppConstants.audioWarning));
    } catch (e) {
      debugPrint('[CAMS] Audio error: $e — trying asset fallback');
      try {
        await _player.play(AssetSource(AppConstants.audioWarning));
      } catch (e2) {
        debugPrint('[CAMS] Asset fallback also failed: $e2');
      }
    }

    
  }

  Future<void> stop() async {
    await _player.stop();
    await _player.setReleaseMode(ReleaseMode.stop); // reset mode after stopping
    try {
      await _channel.invokeMethod('stopSound');
    } catch (e) {
      debugPrint('[CAMS] Stop sound error: $e');
    }
  }

  // ── Helpers ───────────────────────────────────────────────────────

  Future<bool> _isSoundEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(AppConstants.prefSoundEnabled) ?? true;
  }

  Future<String?> _getCriticalSoundUri() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(AppConstants.prefCriticalSoundUri);
  }

  Future<String?> _getWarningSoundUri() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(AppConstants.prefWarningSoundUri);
  }

  void dispose() => _player.dispose();
}