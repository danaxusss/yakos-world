import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../app/app_services.dart';
import '../audio/sounds.dart';
import '../characters/friends.dart';
import '../world/world.dart';
import 'activity_scope.dart';
import 'sticker_book.dart';
import 'stickers.dart';

/// Called by an activity screen when the child finishes a game: saves the
/// activity's sticker and shows confetti, the sticker and the island's friend
/// cheering. Does nothing outside an [ActivityScope] (for example in tests
/// that open a screen directly).
Future<void> celebrateFinish(BuildContext context) async {
  final scope = ActivityScope.maybeOf(context);
  final services = AppServices.maybeOf(context);
  if (scope == null || services == null) return;
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  final book = await StickerBook.load(
    services.db,
    services.settings.activeProfile?.id,
  );
  final isNew = await book.add(scope.activityId);
  final activity = activityById(scope.activityId);
  if (overlay == null || activity == null || !overlay.mounted) return;
  services.sounds.play(Sfx.star);
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => CelebrationOverlay(
      activity: activity,
      friend: scope.friend,
      isNew: isNew,
      stars: book.stars(scope.activityId),
      onDone: () {
        if (entry.mounted) entry.remove();
      },
    ),
  );
  overlay.insert(entry);
}

/// Confetti, the sticker popping in and the friend cheering. Tapping
/// anywhere closes it; it also closes by itself after [duration].
class CelebrationOverlay extends StatefulWidget {
  const CelebrationOverlay({
    super.key,
    required this.activity,
    required this.friend,
    required this.isNew,
    required this.stars,
    required this.onDone,
    this.random,
  });

  final ActivityEntry activity;
  final Friend friend;
  final bool isNew;
  final int stars;
  final VoidCallback onDone;
  final Random? random;

  static const Duration duration = Duration(milliseconds: 3400);

  @override
  State<CelebrationOverlay> createState() => _CelebrationOverlayState();
}

class _CelebrationOverlayState extends State<CelebrationOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: CelebrationOverlay.duration,
  );
  late final List<Confetto> _confetti;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    final random = widget.random ?? Random();
    _confetti = List.generate(90, (_) => Confetto.random(random));
    _controller
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) _finish();
      })
      ..forward();
  }

  void _finish() {
    if (_done) return;
    _done = true;
    widget.onDone();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final island = islandOfActivity(widget.activity.id);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _finish,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          // Fade the whole thing in quickly and out at the end.
          final fade =
              (t < 0.08
                      ? t / 0.08
                      : t > 0.88
                      ? (1 - t) / 0.12
                      : 1.0)
                  .clamp(0.0, 1.0);
          final pop = Curves.elasticOut.transform((t / 0.35).clamp(0.0, 1.0));
          return Opacity(
            opacity: fade,
            child: Stack(
              children: [
                const Positioned.fill(
                  child: ColoredBox(color: Color(0x66000000)),
                ),
                if (!reduceMotion)
                  Positioned.fill(
                    child: CustomPaint(painter: ConfettiPainter(_confetti, t)),
                  ),
                Center(
                  child: Transform.scale(
                    scale: reduceMotion ? 1 : pop,
                    child: Transform.rotate(
                      angle: reduceMotion ? 0 : sin(t * pi * 6) * 0.05,
                      child: StickerBadge(
                        activity: widget.activity,
                        color: island?.color ?? widget.friend.color,
                        size: 200,
                        stars: widget.stars,
                        shine: widget.isNew,
                      ),
                    ),
                  ),
                ),
                PositionedDirectional(
                  bottom: 16,
                  end: 24,
                  child: FriendView(
                    widget.friend,
                    height: 170,
                    motion: YakoMotion.celebrate,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// One piece of confetti: where it starts, how it flies and spins.
class Confetto {
  Confetto(
    this.x,
    this.vx,
    this.vy,
    this.spin,
    this.size,
    this.color,
    this.round,
  );

  factory Confetto.random(Random r) => Confetto(
    0.3 + r.nextDouble() * 0.4,
    (r.nextDouble() - 0.5) * 1.2,
    -0.9 - r.nextDouble() * 0.7,
    (r.nextDouble() - 0.5) * 20,
    6 + r.nextDouble() * 8,
    confettiColors[r.nextInt(confettiColors.length)],
    r.nextBool(),
  );

  final double x;
  final double vx;
  final double vy;
  final double spin;
  final double size;
  final Color color;
  final bool round;
}

const List<Color> confettiColors = [
  Color(0xFFD64541),
  Color(0xFFE8B931),
  Color(0xFF2B9BC4),
  Color(0xFF5DBB63),
  Color(0xFFE85D8A),
  Color(0xFF8E6BC7),
];

/// Confetti bursting up from the middle and drifting down.
class ConfettiPainter extends CustomPainter {
  ConfettiPainter(this.pieces, this.t);

  final List<Confetto> pieces;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    const gravity = 2.2;
    for (final p in pieces) {
      final x = (p.x + p.vx * t) * size.width;
      final y = (0.55 + p.vy * t + gravity * t * t / 2) * size.height;
      if (y > size.height + 20) continue;
      final paint = Paint()..color = p.color;
      canvas
        ..save()
        ..translate(x, y)
        ..rotate(p.spin * t);
      if (p.round) {
        canvas.drawCircle(Offset.zero, p.size / 2, paint);
      } else {
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: p.size,
            height: p.size * 0.5,
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(ConfettiPainter old) => old.t != t;
}
