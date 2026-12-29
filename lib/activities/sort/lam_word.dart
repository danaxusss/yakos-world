import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import 'picture_sort.dart' show Lam;

/// A written word with الـ ("الشمس"), scaled down to fit. With [lam], its lam
/// stands out when it is heard and fades when it is silent.
class LamWord extends StatelessWidget {
  const LamWord(this.word, {super.key, this.lam});

  static const Color heard = Color(0xFF1F6FB2);
  static const Color silent = Color(0xFFB9B2A8);

  final String word;
  final Lam? lam;

  /// Splits [word] into what comes before its lam, the lam with its sukun,
  /// and the rest.
  static (String, String, String) split(String word) {
    final at = word.indexOf('ل');
    if (at < 0) return (word, '', '');
    var end = at + 1;
    if (end < word.length && word[end] == '\u0652') end++;
    return (
      word.substring(0, at),
      word.substring(at, end),
      word.substring(end),
    );
  }

  @override
  Widget build(BuildContext context) {
    final (before, middle, after) = split(word);
    final color = switch (lam) {
      Lam.heard => heard,
      Lam.silent => silent,
      null => null,
    };
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: before),
            TextSpan(
              text: middle,
              style: TextStyle(color: color),
            ),
            TextSpan(text: after),
          ],
        ),
        textDirection: TextDirection.rtl,
        style: const TextStyle(
          fontFamily: 'NotoNaskhArabic',
          fontSize: 24,
          fontWeight: FontWeight.w700,
          height: 1.5,
          color: YakoColors.ink,
        ),
      ),
    );
  }
}
