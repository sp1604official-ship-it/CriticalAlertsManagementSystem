import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/app_constants.dart';
import '../services/sms_service.dart';

class SettingsProvider extends ChangeNotifier {
  List<String> _whitelist = [];
  bool _soundEnabled = true;
  bool _pollingEnabled = true;

  List<String> get whitelist => List.unmodifiable(_whitelist);
  bool get soundEnabled => _soundEnabled;
  bool get pollingEnabled => _pollingEnabled;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _whitelist = prefs.getStringList(AppConstants.prefWhitelist) ?? [];
    _soundEnabled = prefs.getBool(AppConstants.prefSoundEnabled) ?? true;
    _pollingEnabled = prefs.getBool(AppConstants.prefPollingEnabled) ?? true;
    notifyListeners();
  }

  Future<void> addToWhitelist(String number) async {
    final cleaned = number.trim();
    if (cleaned.isEmpty || _whitelist.contains(cleaned)) return;
    _whitelist.add(cleaned);
    await _saveWhitelist();
    await SmsService.instance.reloadWhitelist();
    notifyListeners();
  }

  Future<void> removeFromWhitelist(String number) async {
    _whitelist.remove(number);
    await _saveWhitelist();
    await SmsService.instance.reloadWhitelist();
    notifyListeners();
  }

  Future<void> _saveWhitelist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(AppConstants.prefWhitelist, _whitelist);
  }

  Future<void> setSoundEnabled(bool value) async {
    _soundEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.prefSoundEnabled, value);
    notifyListeners();
  }

  Future<void> setPollingEnabled(bool value) async {
    _pollingEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.prefPollingEnabled, value);
    if (value) {
      await SmsService.instance.startPolling();
    } else {
      SmsService.instance.stopPolling();
    }
    notifyListeners();
  }
}