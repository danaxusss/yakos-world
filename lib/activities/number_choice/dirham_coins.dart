import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../l10n/generated/app_localizations.dart';
import 'beach_scenes.dart';
import '../../content/numerals.dart';

const Color _silver = Color(0xFFC9CED6);
const Color _silverDark = Color(0xFF8E96A3);
const Color _gold = Color(0xFFE2B54A);
const Color _goldDark = Color(0xFFA9802A);

/// Moroccan dirham coins dropped on the shop counter, one after another.
class DirhamPile extends StatelessWidget {
  const DirhamPile({super.key, required this.coins});

  /// Coin values in dirhams: 1, 2, 5 or 10.
  final List<int> coins;

  @override
  Widget build(BuildContext context) {
    final symbol = AppLocalizations.of(context).dirhamSymbol;
    return BeachBackdrop(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, c) {
            final n = coins.length;
            final columns = n <= 4 ? n : (n <= 6 ? 3 : 4);
            final rows = (n / max(columns, 1)).ceil();
            final size =
                min(
                  c.maxWidth / max(columns, 1),
                  c.maxHeight / max(rows, 1),
                ).clamp(24.0, 170.0) *
                0.85;
            return Center(
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: size * 0.1,
                runSpacing: size * 0.08,
                children: [
                  for (var i = 0; i < n; i++)
                    _DropIn(
                      delay: i / max(n, 1),
                      child: SizedBox.square(
                        dimension: size,
                        child: Center(
                          child: DirhamCoin(
                            value: coins[i],
                            symbol: symbol,
                            size: size * coinScale(coins[i]),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Bigger coins are worth more, as with the real ones.
double coinScale(int value) => switch (value) {
  1 => 0.72,
  2 => 0.8,
  5 => 0.9,
  _ => 1.0,
};

/// Each coin drops in with a little bounce, the next a moment later.
class _DropIn extends StatelessWidget {
  const _DropIn({required this.delay, required this.child});

  /// 0 to 1: where in the drop the coin starts.
  final double delay;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final start = delay * 0.6;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1400),
      curve: Interval(start, min(1.0, start + 0.4), curve: Curves.elasticOut),
      builder: (context, t, child) =>
          Transform.scale(scale: t.clamp(0.0, 1.2), child: child),
      child: child,
    );
  }
}

/// One dirham coin painted in code: 1 and 2 DH are silver, 5 DH has a gold
/// ring round a silver centre and 10 DH a silver ring round a gold centre.
/// The value and [symbol] are written on its face.
class DirhamCoin extends StatelessWidget {
  const DirhamCoin({
    super.key,
    required this.value,
    required this.symbol,
    required this.size,
  });

  final int value;
  final String symbol;
  final double size;

  @override
  Widget build(BuildContext context) {
    final (ring, centre) = switch (value) {
      5 => (_gold, _silver),
      10 => (_silver, _gold),
      _ => (_silver, _silver),
    };
    final painted = SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _CoinPainter(ring: ring, centre: centre),
        child: Padding(
          padding: EdgeInsets.all(size * 0.24),
          child: FittedBox(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  formatNumber(value),
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(
                    fontFamily: 'Andika',
                    fontWeight: FontWeight.w700,
                    fontSize: 40,
                    height: 1,
                    color: YakoColors.ink,
                  ),
                ),
                Text(
                  symbol,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: YakoColors.ink.withValues(alpha: 0.75),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    // The illustrated coin, with the painted one as a fallback.
    return Image.asset(
      'assets/pictures/money/coin_$value.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => painted,
    );
  }
}

Color _darker(Color c) => c == _gold ? _goldDark : _silverDark;

class _CoinPainter extends CustomPainter {
  _CoinPainter({required this.ring, required this.centre});

  final Color ring;
  final Color centre;

  @override
  void paint(Canvas canvas, Size size) {
    final r = min(size.width, size.height) / 2;
    final c = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(
      c + Offset(r * 0.04, r * 0.08),
      r,
      Paint()..color = YakoColors.ink.withValues(alpha: 0.18),
    );
    canvas.drawCircle(c, r, Paint()..color = _darker(ring));
    canvas.drawCircle(
      c,
      r * 0.93,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.4, -0.4),
          colors: [Color.lerp(ring, Colors.white, 0.5)!, ring],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    // Milled edge.
    final ridge = Paint()
      ..color = _darker(ring).withValues(alpha: 0.6)
      ..strokeWidth = max(1, r * 0.02);
    for (var i = 0; i < 48; i++) {
      final a = i / 48 * 2 * pi;
      final d = Offset(cos(a), sin(a));
      canvas.drawLine(c + d * r * 0.86, c + d * r * 0.93, ridge);
    }
    canvas.drawCircle(c, r * 0.72, Paint()..color = _darker(centre));
    canvas.drawCircle(
      c,
      r * 0.68,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.4, -0.4),
          colors: [Color.lerp(centre, Colors.white, 0.55)!, centre],
        ).createShader(Rect.fromCircle(center: c, radius: r * 0.7)),
    );
  }

  @override
  bool shouldRepaint(_CoinPainter old) =>
      old.ring != ring || old.centre != centre;
}
