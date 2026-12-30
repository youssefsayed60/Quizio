import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

abstract class AppNumberFormatter {
  static String toArabicNumber(String input) {
    const englishToArabicDigits = {
      '0': '٠',
      '1': '١',
      '2': '٢',
      '3': '٣',
      '4': '٤',
      '5': '٥',
      '6': '٦',
      '7': '٧',
      '8': '٨',
      '9': '٩',
    };
    return input.split('').map((e) => englishToArabicDigits[e] ?? e).join();
  }

  /// Formats [input] (String, int, double, etc.) for the active language in [context].
  /// If the current locale language is Arabic ('ar'), converts English digits to Arabic-Indic digits.
  static String format(BuildContext context, dynamic input) {
    final str = input?.toString() ?? '';
    if (context.locale.languageCode == 'ar') {
      return toArabicNumber(str);
    }
    return str;
  }
}

extension AppNumberLocalizationExt on String {
  /// Localizes digits in this string to Arabic digits if active locale is Arabic.
  String trNum(BuildContext context) => AppNumberFormatter.format(context, this);
}

extension AppIntLocalizationExt on int {
  /// Converts integer to string and translates digits to Arabic if active locale is Arabic.
  String trNum(BuildContext context) => AppNumberFormatter.format(context, this);
}

extension AppDoubleLocalizationExt on double {
  /// Converts double to string and translates digits to Arabic if active locale is Arabic.
  String trNum(BuildContext context) => AppNumberFormatter.format(context, this);
}
