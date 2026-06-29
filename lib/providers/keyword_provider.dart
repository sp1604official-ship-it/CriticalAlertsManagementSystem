import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/keyword_constants.dart';

/// Manages user-configurable keyword lists for each severity level.
/// Falls back to default keywords if user hasn't customized them.
class KeywordProvider extends ChangeNotifier {
  List<String> _highKeywords   = [];
  List<String> _mediumKeywords = [];
  List<String> _lowKeywords    = [];

  List<String> get highKeywords   => List.unmodifiable(_highKeywords);
  List<String> get mediumKeywords => List.unmodifiable(_mediumKeywords);
  List<String> get lowKeywords    => List.unmodifiable(_lowKeywords);

  // ── Load ──────────────────────────────────────────────────────────

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();

    // Load saved keywords or fall back to defaults
    final savedHigh = prefs.getStringList(AppConstants.prefHighKeywords);
    final savedMed  = prefs.getStringList(AppConstants.prefMediumKeywords);
    final savedLow  = prefs.getStringList(AppConstants.prefLowKeywords);

    _highKeywords   = savedHigh   ?? List.from(KeywordConstants.highKeywords);
    _mediumKeywords = savedMed    ?? List.from(KeywordConstants.mediumKeywords);
    _lowKeywords    = savedLow    ?? List.from(KeywordConstants.lowKeywords);

    notifyListeners();
  }

  // ── Add Keywords ──────────────────────────────────────────────────

  Future<void> addHighKeyword(String keyword) async {
    final kw = keyword.trim().toUpperCase();
    if (kw.isEmpty || _highKeywords.contains(kw)) return;
    _highKeywords.add(kw);
    await _saveHigh();
    notifyListeners();
  }

  Future<void> addMediumKeyword(String keyword) async {
    final kw = keyword.trim().toUpperCase();
    if (kw.isEmpty || _mediumKeywords.contains(kw)) return;
    _mediumKeywords.add(kw);
    await _saveMedium();
    notifyListeners();
  }

  Future<void> addLowKeyword(String keyword) async {
    final kw = keyword.trim().toUpperCase();
    if (kw.isEmpty || _lowKeywords.contains(kw)) return;
    _lowKeywords.add(kw);
    await _saveLow();
    notifyListeners();
  }

  // ── Remove Keywords ───────────────────────────────────────────────

  Future<void> removeHighKeyword(String keyword) async {
    _highKeywords.remove(keyword);
    await _saveHigh();
    notifyListeners();
  }

  Future<void> removeMediumKeyword(String keyword) async {
    _mediumKeywords.remove(keyword);
    await _saveMedium();
    notifyListeners();
  }

  Future<void> removeLowKeyword(String keyword) async {
    _lowKeywords.remove(keyword);
    await _saveLow();
    notifyListeners();
  }

  // ── Reset to Defaults ─────────────────────────────────────────────

  Future<void> resetToDefaults() async {
    _highKeywords   = List.from(KeywordConstants.highKeywords);
    _mediumKeywords = List.from(KeywordConstants.mediumKeywords);
    _lowKeywords    = List.from(KeywordConstants.lowKeywords);
    await _saveHigh();
    await _saveMedium();
    await _saveLow();
    notifyListeners();
  }

  // ── Save ──────────────────────────────────────────────────────────

  Future<void> _saveHigh() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(AppConstants.prefHighKeywords, _highKeywords);
  }

  Future<void> _saveMedium() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(AppConstants.prefMediumKeywords, _mediumKeywords);
  }

  Future<void> _saveLow() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(AppConstants.prefLowKeywords, _lowKeywords);
  }
}