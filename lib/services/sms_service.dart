import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:telephony/telephony.dart';

import '../core/constants/app_constants.dart';
import '../core/constants/keyword_constants.dart';
import '../core/utils/encryption_util.dart';
import '../data/models/sms_model.dart';
import '../data/repositories/sms_repository.dart';
import 'notification_service.dart';
import 'audio_service.dart';

typedef OnNewSmsCallback = void Function(SmsModel message);

class SmsService {
  static final SmsService _instance = SmsService._internal();
  factory SmsService() => _instance;
  SmsService._internal();
  static SmsService get instance => _instance;

  final Telephony _telephony = Telephony.instance;
  final SmsRepository _repository = SmsRepository();
  final NotificationService _notifications = NotificationService.instance;
  final AudioService _audio = AudioService.instance;

  Timer? _pollingTimer;
  Timer? _heartbeatTimer;
  int _lastProcessedTimestamp = 0;
  bool _isRunning = false;

  OnNewSmsCallback? onNewSms;
  Set<String> _whitelist = {};

  // ── Start / Stop ──────────────────────────────────────────────────

  Future<void> startPolling() async {
    if (_isRunning) return;
    _isRunning = true;

    await _loadWhitelist();
    _lastProcessedTimestamp = await _getLastTimestamp();

    // Tell Kotlin service Flutter is active
    await _setFlutterActive(true);

    // Heartbeat every 3 seconds so Kotlin knows Flutter is still alive
    _heartbeatTimer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => _setFlutterActive(true),
    );

    _pollingTimer = Timer.periodic(
      AppConstants.pollingInterval,
      (_) => _pollInbox(),
    );

    debugPrint('[CAMS] Flutter SMS polling started.');
  }

  void stopPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _isRunning = false;
    _setFlutterActive(false);
    debugPrint('[CAMS] Flutter SMS polling stopped.');
  }

  bool get isRunning => _isRunning;

  // ── Polling ───────────────────────────────────────────────────────

  Future<void> _pollInbox() async {
    await _setFlutterActive(true);

    try {
      final messages = await _telephony.getInboxSms(
        columns: [SmsColumn.ADDRESS, SmsColumn.BODY, SmsColumn.DATE],
        filter: SmsFilter.where(SmsColumn.DATE)
            .greaterThan(_lastProcessedTimestamp.toString()),
        sortOrder: [OrderBy(SmsColumn.DATE, sort: Sort.ASC)],
      );

      if (messages == null || messages.isEmpty) return;

      for (final raw in messages) {
        await _processRawSms(raw);
      }

      if (messages.isNotEmpty) {
        final newest = messages.last.date ?? 0;
        _lastProcessedTimestamp = newest;
        await _saveLastTimestamp(newest);
      }
    } catch (e) {
      debugPrint('[CAMS] Polling error: $e');
    }
  }

  // ── Process SMS ───────────────────────────────────────────────────

  Future<void> _processRawSms(SmsMessage raw) async {
    final String sender = raw.address ?? 'Unknown';
    final String body   = raw.body    ?? '';
    final int    tsMs   = raw.date    ?? DateTime.now().millisecondsSinceEpoch;

    if (!_isInWhitelist(sender)) {
      debugPrint('[CAMS] Discarded from non-whitelisted: $sender');
      return;
    }

    final String bodyUpper = body.toUpperCase();
    final String severity  = await _detectSeverity(bodyUpper);
    final bool isCritical  = severity == AppConstants.sevHigh;
    final String category  = _detectCategory(bodyUpper);
    final String encrypted = EncryptionUtil.instance.encrypt(body);

    final SmsModel model = SmsModel(
      sender: sender,
      body: body,
      bodyEncrypted: encrypted,
      timestamp: DateTime.fromMillisecondsSinceEpoch(tsMs),
      category: category,
      severity: severity,
      isRead: false,
      isCritical: isCritical,
      isWhitelisted: true,
    );

    final int savedId = await _repository.saveMessage(model);
    final SmsModel savedModel = model.copyWith(id: savedId);

    debugPrint('[CAMS] Saved id=$savedId severity=$severity');

    await _triggerAlerts(savedModel);
    onNewSms?.call(savedModel);
  }

  // ── Alerts ────────────────────────────────────────────────────────

  Future<void> _triggerAlerts(SmsModel model) async {
    switch (model.severity) {
      case AppConstants.sevHigh:
        await _notifications.showCriticalAlert(
          id: model.id ?? DateTime.now().millisecond,
          sender: model.sender,
          body: model.body,
        );
        await _audio.playCriticalAlarm();
        break;
      case AppConstants.sevMedium:
        await _notifications.showWarningAlert(
          id: model.id ?? DateTime.now().millisecond,
          sender: model.sender,
          body: model.body,
        );
        await _audio.playWarningBeep();
        break;
      default:
        await _notifications.showGeneralMessage(
          id: model.id ?? DateTime.now().millisecond,
          sender: model.sender,
          body: model.body,
        );
        break;
    }
  }

  // ── Detection ─────────────────────────────────────────────────────

  Future<String> _detectSeverity(String bodyUpper) async {
    // Load custom keywords from SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    
    final highKws = prefs.getStringList(AppConstants.prefHighKeywords) 
        ?? KeywordConstants.highKeywords;
    final medKws  = prefs.getStringList(AppConstants.prefMediumKeywords) 
        ?? KeywordConstants.mediumKeywords;
    final lowKws  = prefs.getStringList(AppConstants.prefLowKeywords) 
        ?? KeywordConstants.lowKeywords;

    for (final kw in highKws) {
      if (bodyUpper.contains(kw)) return AppConstants.sevHigh;
    }
    for (final kw in medKws) {
      if (bodyUpper.contains(kw)) return AppConstants.sevMedium;
    }
    for (final kw in lowKws) {
      if (bodyUpper.contains(kw)) return AppConstants.sevLow;
    }
    return AppConstants.sevNone;
  }

  String _detectCategory(String bodyUpper) {
    for (final kw in KeywordConstants.otpKeywords) {
      if (bodyUpper.contains(kw)) return AppConstants.catOtp;
    }
    for (final kw in [
      ...KeywordConstants.highKeywords,
      ...KeywordConstants.mediumKeywords,
    ]) {
      if (bodyUpper.contains(kw)) return AppConstants.catAlert;
    }
    return AppConstants.catGeneral;
  }

  // ── Whitelist ─────────────────────────────────────────────────────

  bool _isInWhitelist(String sender) {
    if (_whitelist.isEmpty) return false;
    final senderDigits = sender.replaceAll(RegExp(r'[^0-9]'), '');

    return _whitelist.any((w) {
      final wDigits = w.replaceAll(RegExp(r'[^0-9]'), '');

    // Only attempt digit-based (phone number) matching when BOTH sides
    // have a realistic number of digits. This prevents alphanumeric
    // Sender IDs (which strip down to "") from matching every phone
    // number in the whitelist via endsWith("").
      if (wDigits.length >= 7 && senderDigits.length >= 7) {
        return senderDigits == wDigits ||
            senderDigits.endsWith(wDigits) ||
            wDigits.endsWith(senderDigits);
      }

    // Otherwise require an exact, case-insensitive string match
    // (covers TRAI Sender IDs and short codes).
      return sender.toUpperCase().trim() == w.toUpperCase().trim();
    });
  }

  Future<void> _loadWhitelist() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> stored =
        prefs.getStringList(AppConstants.prefWhitelist) ?? [];
    _whitelist = stored.toSet();
    debugPrint('[CAMS] Flutter whitelist: $_whitelist');
  }

  Future<void> reloadWhitelist() async => await _loadWhitelist();

  // ── Helpers ───────────────────────────────────────────────────────

  Future<int> _getLastTimestamp() async {
    final prefs  = await SharedPreferences.getInstance();
    final stored = prefs.getInt('last_sms_ts') ?? 0;
    if (stored == 0) {
      final now = DateTime.now().millisecondsSinceEpoch;
      await prefs.setInt('last_sms_ts', now);
      return now;
    }
    return stored;
  }

  Future<void> _saveLastTimestamp(int ts) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('last_sms_ts', ts);
  }

  Future<void> _setFlutterActive(bool active) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
      'flutter_active_ts',
      active ? DateTime.now().millisecondsSinceEpoch : 0,
    );
  }
}