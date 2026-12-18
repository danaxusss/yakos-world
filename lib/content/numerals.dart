/// Digits shown to the child. Every number on screen goes through
/// [formatNumber], so a parent setting for Eastern Arabic digits only has to
/// change [currentNumerals].
enum Numerals {
  /// 0123456789, as taught in Moroccan schools. The default in every
  /// language.
  western,

  /// ٠١٢٣٤٥٦٧٨٩, as used in the Mashriq.
  eastern,
}

/// The digits the app shows. Western for now; a later parent setting can
/// switch it.
Numerals currentNumerals = Numerals.western;

const String _eastern = '٠١٢٣٤٥٦٧٨٩';

/// [n] written with [numerals] (default: [currentNumerals]).
String formatNumber(int n, {Numerals? numerals}) =>
    formatDigits('$n', numerals: numerals);

/// Replaces the Western digits in [text], e.g. a time `3:30`, with
/// [numerals] (default: [currentNumerals]). Other characters stay.
String formatDigits(String text, {Numerals? numerals}) {
  switch (numerals ?? currentNumerals) {
    case Numerals.western:
      return text;
    case Numerals.eastern:
      final out = StringBuffer();
      for (final unit in text.codeUnits) {
        final d = unit - 0x30;
        out.write(d >= 0 && d <= 9 ? _eastern[d] : String.fromCharCode(unit));
      }
      return out.toString();
  }
}
