import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/app_constants.dart';

/// Handles launching Android's built-in sound picker
/// and saving the selected sound URI to SharedPreferences
class SoundPickerService {
  static const MethodChannel _channel =
      MethodChannel('com.example.my_app/sound_picker');

  // ── Pick Sounds ───────────────────────────────────────────────────

  /// Opens Android sound picker for CRITICAL alert sound
  /// Returns selected URI string or null if cancelled
  static Future<String?> pickCriticalSound() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final currentUri =
          prefs.getString(AppConstants.prefCriticalSoundUri);

      final String? uri = await _channel.invokeMethod(
        'pickCriticalSound',
        {'currentUri': currentUri},
      );

      if (uri != null) {
        await prefs.setString(AppConstants.prefCriticalSoundUri, uri);
        debugPrint('[CAMS] Critical sound saved: $uri');
      }
      return uri;
    } catch (e) {
      debugPrint('[CAMS] Sound picker error: $e');
      return null;
    }
  }

  /// Opens Android sound picker for WARNING alert sound
  /// Returns selected URI string or null if cancelled
  static Future<String?> pickWarningSound() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final currentUri =
          prefs.getString(AppConstants.prefWarningSoundUri);

      final String? uri = await _channel.invokeMethod(
        'pickWarningSound',
        {'currentUri': currentUri},
      );

      if (uri != null) {
        await prefs.setString(AppConstants.prefWarningSoundUri, uri);
        debugPrint('[CAMS] Warning sound saved: $uri');
      }
      return uri;
    } catch (e) {
      debugPrint('[CAMS] Sound picker error: $e');
      return null;
    }
  }

  // ── Get Saved Sounds ──────────────────────────────────────────────

  /// Get currently saved critical sound URI
  /// Returns null if none saved (will use default asset)
  static Future<String?> getCriticalSoundUri() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(AppConstants.prefCriticalSoundUri);
  }

  /// Get currently saved warning sound URI
  /// Returns null if none saved (will use default asset)
  static Future<String?> getWarningSoundUri() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(AppConstants.prefWarningSoundUri);
  }

  // ── Reset Sounds ──────────────────────────────────────────────────

  /// Reset critical sound to default asset
  static Future<void> resetCriticalSound() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConstants.prefCriticalSoundUri);
    debugPrint('[CAMS] Critical sound reset to default');
  }

  /// Reset warning sound to default asset
  static Future<void> resetWarningSound() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConstants.prefWarningSoundUri);
    debugPrint('[CAMS] Warning sound reset to default');
  }

  // ── Get Display Names ─────────────────────────────────────────────

  /// Get display name of saved critical sound
  /// Returns "Default" if no custom sound saved
  static Future<String> getCriticalSoundName() async {
    final uri = await getCriticalSoundUri();
    if (uri == null) return 'Default (alert_critical)';
    final parts = uri.split('/');
    return parts.last.isNotEmpty ? parts.last : 'Custom Sound';
  }

  /// Get display name of saved warning sound
  /// Returns "Default" if no custom sound saved
  static Future<String> getWarningSoundName() async {
    final uri = await getWarningSoundUri();
    if (uri == null) return 'Default (alert_warning)';
    final parts = uri.split('/');
    return parts.last.isNotEmpty ? parts.last : 'Custom Sound';
  }
}