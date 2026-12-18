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

/// Andika for Latin scripts, Noto Naskh Arabic for Arabic. Noto Sans
/// Tifinagh is always a fallback, so Amazigh letters show in every language.
String fontFamilyFor(Locale locale) =>
    locale.languageCode == 'ar' ? 'NotoNaskhArabic' : 'Andika';

/// Font for Tifinagh (Amazigh) letters.
const String tifinaghFontFamily = 'NotoSansTifinagh';

/// The app theme. [highContrast] (a parent setting, or the device's own
/// accessibility setting) uses a white background, black text and stronger
/// colours.
ThemeData yakoTheme(Locale locale, {bool highContrast = false}) {
  final family = fontFamilyFor(locale);
  final fallback = family == 'Andika' ? 'NotoNaskhArabic' : 'Andika';
  final background = highContrast ? Colors.white : YakoColors.sand;
  final ink = highContrast ? Colors.black : YakoColors.ink;
  final base = ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: YakoColors.sea,
      surface: background,
      contrastLevel: highContrast ? 1.0 : 0.0,
    ),
    scaffoldBackgroundColor: background,
    fontFamily: family,
    fontFamilyFallback: [fallback, tifinaghFontFamily],
    pageTransitionsTheme: yakoPageTransitions,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: ink, displayColor: ink),
  );
}
