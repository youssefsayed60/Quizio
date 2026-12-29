import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTheme {
  /// Builds the theme for the active brightness and UI language.
  /// English uses Plus Jakarta Sans; Arabic uses Cairo which has proper
  /// Arabic glyph coverage and a friendly geometric look.
  static ThemeData build({
    required Brightness brightness,
    required String languageCode,
  }) {
    final isDark = brightness == Brightness.dark;

    // AppColors getters are brightness-aware globals — sync the flag BEFORE
    // resolving any palette color, otherwise the theme is built with the
    // previous brightness and toggling feels broken.
    AppColors.isDark = isDark;

    final isArabic = languageCode == 'ar';
    final baseTextTheme = isArabic
        ? GoogleFonts.cairoTextTheme()
        : GoogleFonts.plusJakartaSansTextTheme();
    final textTheme = _themedTextTheme(baseTextTheme);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        centerTitle: true,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness:
              isDark ? Brightness.light : Brightness.dark,
          statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        ),
        iconTheme: IconThemeData(color: AppColors.textPrimary),
        titleTextStyle: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
      ),
      colorScheme: isDark
          ? ColorScheme.dark(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              primaryContainer: AppColors.primaryContainer,
              secondary: AppColors.secondary,
              onSecondary: Colors.white,
              secondaryContainer: AppColors.secondaryContainer,
              tertiary: AppColors.tertiary,
              onTertiary: Colors.black,
              tertiaryContainer: AppColors.tertiaryContainer,
              surface: AppColors.surface,
              onSurface: AppColors.textPrimary,
              error: AppColors.error,
              onError: Colors.white,
            )
          : ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              primaryContainer: AppColors.primaryContainer,
              secondary: AppColors.secondary,
              onSecondary: Colors.white,
              secondaryContainer: AppColors.secondaryContainer,
              tertiary: AppColors.tertiary,
              onTertiary: Colors.black,
              tertiaryContainer: AppColors.tertiaryContainer,
              surface: AppColors.surface,
              onSurface: AppColors.textPrimary,
              error: AppColors.error,
              onError: Colors.white,
            ),
      textTheme: textTheme,
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: AppColors.border.withValues(alpha: 0.6),
        thickness: 1,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          side: BorderSide(color: AppColors.border, width: 1.5),
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        hintStyle: TextStyle(color: AppColors.textSecondary),
        labelStyle: TextStyle(color: AppColors.textSecondary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide:
              const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: const BorderSide(color: AppColors.error),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.surfaceElevated,
        contentTextStyle: TextStyle(color: AppColors.textPrimary),
        behavior: SnackBarBehavior.floating,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.white
              : AppColors.textMuted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.primary
              : AppColors.border,
        ),
      ),
    );
  }

  /// Keeps the legacy getters working for any code still referencing them.
  static ThemeData get darkTheme =>
      build(brightness: Brightness.dark, languageCode: 'en');
  static ThemeData get lightTheme =>
      build(brightness: Brightness.light, languageCode: 'en');

  /// Applies the app's text colors onto a GoogleFonts text theme while
  /// preserving each style's size/weight.
  static TextTheme _themedTextTheme(TextTheme base) {
    TextStyle? paint(TextStyle? s, Color color) =>
        s?.copyWith(color: color);

    return base.copyWith(
      displayLarge: paint(base.displayLarge, AppColors.textPrimary),
      displayMedium: paint(base.displayMedium, AppColors.textPrimary),
      displaySmall: paint(base.displaySmall, AppColors.textPrimary),
      headlineLarge: paint(base.headlineLarge, AppColors.textPrimary),
      headlineMedium: paint(base.headlineMedium, AppColors.textPrimary),
      headlineSmall: paint(base.headlineSmall, AppColors.textPrimary),
      titleLarge: paint(base.titleLarge, AppColors.textPrimary),
      titleMedium: paint(base.titleMedium, AppColors.textPrimary),
      titleSmall: paint(base.titleSmall, AppColors.textPrimary),
      bodyLarge: paint(base.bodyLarge, AppColors.textPrimary),
      bodyMedium: paint(base.bodyMedium, AppColors.textSecondary),
      bodySmall: paint(base.bodySmall, AppColors.textMuted),
      labelLarge: paint(base.labelLarge, AppColors.textPrimary),
      labelMedium: paint(base.labelMedium, AppColors.textSecondary),
      labelSmall: paint(base.labelSmall, AppColors.textMuted),
    );
  }
}
