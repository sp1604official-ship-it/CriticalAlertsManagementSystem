class KeywordConstants {
  KeywordConstants._();

  static const List<String> highKeywords = [
    'CRITICAL',
    'FATAL',
    'ERROR',
    'FAIL',
    'FAILURE',
    'DOWN',
    'CRASH',
    'OUTAGE',
  ];

  static const List<String> mediumKeywords = [
    'WARNING',
    'WARN',
    'ALERT',
    'ATTENTION',
    'CAUTION',
    'DEGRADED',
    'SLOW',
    'THRESHOLD',
  ];

  static const List<String> lowKeywords = [
    'INFO',
    'STATUS',
    'OK',
    'ONLINE',
    'RESTORED',
    'RESOLVED',
    'UPDATE',
  ];

  static const List<String> otpKeywords = [
    'OTP',
    'ONE TIME',
    'VERIFICATION CODE',
    'VERIFY',
    'AUTH CODE',
    'PASSCODE',
  ];
}