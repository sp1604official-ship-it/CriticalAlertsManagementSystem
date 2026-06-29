import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  static const Color backgroundDark   = Color(0xFF0D1117);
  static const Color surfaceDark      = Color(0xFF161B22);
  static const Color cardDark         = Color(0xFF21262D);
  static const Color borderDark       = Color(0xFF30363D);

  static const Color accentBlue       = Color(0xFF58A6FF);
  static const Color severityCritical = Color(0xFFFF4444);
  static const Color severityWarning  = Color(0xFFFFB800);
  static const Color severityLow      = Color(0xFF3FB950);
  static const Color severityNone     = Color(0xFF8B949E);

  static const Color textPrimary      = Color(0xFFE6EDF3);
  static const Color textSecondary    = Color(0xFF8B949E);
  static const Color textMuted        = Color(0xFF484F58);

  static const Color unreadIndicator  = Color(0xFF58A6FF);

  static Color severityColor(String severity) {
    switch (severity.toUpperCase()) {
      case 'HIGH':    return severityCritical;
      case 'MEDIUM':  return severityWarning;
      case 'LOW':     return severityLow;
      default:        return severityNone;
    }
  }

  static Color categoryColor(String category) {
    switch (category.toUpperCase()) {
      case 'ALERT':   return severityCritical;
      case 'OTP':     return severityWarning;
      case 'GENERAL': return accentBlue;
      case 'SPAM':    return textMuted;
      default:        return severityNone;
    }
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: backgroundDark,
      colorScheme: const ColorScheme.dark(
        surface: backgroundDark,
        surfaceContainer: surfaceDark,
        primary: accentBlue,
        error: severityCritical,
      ),
      cardTheme: CardThemeData(
        color: cardDark,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: borderDark, width: 1),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: backgroundDark,
        foregroundColor: textPrimary,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(color: textPrimary, fontWeight: FontWeight.bold),
        bodyLarge:  TextStyle(color: textPrimary,    fontSize: 14),
        bodyMedium: TextStyle(color: textSecondary,  fontSize: 13),
        bodySmall:  TextStyle(color: textMuted,      fontSize: 12),
        labelSmall: TextStyle(color: textSecondary,  fontSize: 11, letterSpacing: 0.8),
      ),
      dividerTheme: const DividerThemeData(
        color: borderDark,
        thickness: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardDark,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: borderDark),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: borderDark),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: accentBlue, width: 1.5),
        ),
        hintStyle: const TextStyle(color: textMuted),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? accentBlue : textMuted),
        trackColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? accentBlue.withOpacity(0.3)
                : cardDark),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: accentBlue,
        foregroundColor: backgroundDark,
      ),
    );
  }
}