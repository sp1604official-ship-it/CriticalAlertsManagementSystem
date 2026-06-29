class AppConstants {
  AppConstants._();

  static const String dbName = 'cams_database.db';
  static const int dbVersion = 1;
  static const String tableMessages = 'messages';

  static const String prefWhitelist = 'sender_whitelist';
  static const String prefKeywords = 'custom_keywords';
  static const String prefPollingEnabled = 'polling_enabled';
  static const String prefSoundEnabled = 'sound_enabled';
  static const String prefHighKeywords   = 'custom_high_keywords';
  static const String prefMediumKeywords = 'custom_medium_keywords';
  static const String prefLowKeywords    = 'custom_low_keywords';
  static const String prefEncryptionKey = 'aes_key_b64';
  static const String prefEncryptionIv = 'aes_iv_b64';
  
  static const String prefCriticalSoundUri = 'critical_sound_uri';
  static const String prefWarningSoundUri  = 'warning_sound_uri';

  static const Duration pollingInterval = Duration(seconds: 2);
  static const int smsInboxQueryLimit = 50;

  static const String notifChannelCriticalId = 'cams_critical_v2';
  static const String notifChannelCriticalName = 'Critical Alerts';
  static const String notifChannelWarningId = 'cams_warning_v2';
  static const String notifChannelWarningName = 'Warning Alerts';
  static const String notifChannelGeneralId = 'cams_general_v2';
  static const String notifChannelGeneralName = 'General Messages';

  static const String catAlert = 'ALERT';
  static const String catOtp = 'OTP';
  static const String catPersonal = 'PERSONAL';
  static const String catSpam = 'SPAM';
  static const String catGeneral = 'GENERAL';

  static const String sevHigh = 'HIGH';
  static const String sevMedium = 'MEDIUM';
  static const String sevLow = 'LOW';
  static const String sevNone = 'NONE';

  static const String audioCritical = 'audio/alert_critical.wav';
  static const String audioWarning = 'audio/alert_warning.wav';
}