import 'package:flutter/material.dart';

/// App-wide color palette.
///
/// Brand colors are constant across themes. Neutral colors (backgrounds,
/// surfaces, borders, text) resolve against [isDark], which is kept in sync
/// with the active [ThemeData.brightness] by the app shell — so every screen
/// automatically follows light/dark mode without per-widget changes.
abstract class AppColors {
  // ---------------------------------------------------------------------------
  // Brightness flag — updated by the theme bridge in MaterialApp.builder.
  // ---------------------------------------------------------------------------
  static bool isDark = true;

  // Brand / Main Colors (same in both themes)
  static const Color primary = Color(0xFF4F46E5);
  static const Color primaryLight = Color(0xFF818CF8);
  static const Color primaryContainer = Color(0xFFC7D2FE);

  static const Color secondary = Color(0xFF7C3AED);
  static const Color secondaryLight = Color(0xFFA78BFA);
  static const Color secondaryContainer = Color(0xFFDDD6FE);

  static const Color tertiary = Color(0xFFF59E0B);
  static const Color tertiaryLight = Color(0xFFFBBF24);
  static const Color tertiaryContainer = Color(0xFFFEF3C7);

  // Status Colors
  static const Color error = Color(0xFFEF4444);
  static const Color success = Color(0xFF10B981);

  // Neutral / Background Colors — brightness aware
  static Color get background =>
      isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9);
  static Color get surface =>
      isDark ? const Color(0xFF1E293B) : const Color(0xFFFFFFFF);
  static Color get surfaceElevated =>
      isDark ? const Color(0xFF162033) : const Color(0xFFEFF4F8);
  static Color get surfaceCard =>
      isDark ? const Color(0xFF172033) : const Color(0xFFFFFFFF);
  static Color get border =>
      isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);

  // Text Colors — brightness aware
  static Color get textPrimary =>
      isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
  static Color get textSecondary =>
      isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);
  static Color get textMuted =>
      isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8);
}
