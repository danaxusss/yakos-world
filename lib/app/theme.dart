import 'package:material_ui/material_ui.dart';

import 'transitions.dart';

/// Warm Mediterranean palette from the plan.
abstract final class YakoColors {
  static const Color sand = Color(0xFFF6E7C8);
  static const Color olive = Color(0xFF7A8B3C);
  static const Color sea = Color(0xFF2B7A9B);
  static const Color terracotta = Color(0xFFC8643B);
  static const Color ink = Color(0xFF3D3227);
}

/// Andika for Latin scripts, Noto Naskh Arabic for Arabic.
String fontFamilyFor(Locale locale) =>
    locale.languageCode == 'ar' ? 'NotoNaskhArabic' : 'Andika';

ThemeData yakoTheme(Locale locale) {
  final family = fontFamilyFor(locale);
  final fallback = family == 'Andika' ? 'NotoNaskhArabic' : 'Andika';
  final base = ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: YakoColors.sea,
      surface: YakoColors.sand,
    ),
    scaffoldBackgroundColor: YakoColors.sand,
    fontFamily: family,
    fontFamilyFallback: [fallback],
    pageTransitionsTheme: yakoPageTransitions,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: YakoColors.ink,
      displayColor: YakoColors.ink,
    ),
  );
}
