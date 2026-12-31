import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../app/app_services.dart';
import '../audio/sounds.dart';
import '../characters/cousin_view.dart';
import '../characters/friends.dart';
import '../widgets/motion_prefs.dart';
import '../widgets/yako_image.dart';
import '../world/world.dart';
import 'activity_scope.dart';
import 'celebration_effects.dart';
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

/// Who jumps in to celebrate beside the island's friend.
enum CelebrationGuest {
  yako,
  fati,
  jasmine,
  jawhar,
  lyna;

  /// The cousin, or null for Yako.
  Cousin? get cousin => switch (this) {
    yako => null,
    fati => Cousin.fati,
    jasmine => Cousin.jasmine,
    jawhar => Cousin.jawhar,
    lyna => Cousin.lyna,
  };
}

/// A party effect, the sticker popping in, the friend cheering and Yako or a
/// cousin jumping in. The effect and the guest change from game to game.
/// Tapping anywhere closes it (after [tapGuard]); it also closes by itself
/// after [duration].
class CelebrationOverlay extends StatefulWidget {
  const CelebrationOverlay({
    super.key,
    required this.activity,
    required this.friend,
    required this.isNew,
    required this.stars,
    required this.onDone,
    this.random,
    this.style,
    this.guest,
  });

  final ActivityEntry activity;
  final Friend friend;
  final bool isNew;
  final int stars;
  final VoidCallback onDone;
  final Random? random;

  /// The party effect; random when null.
  final CelebrationStyle? style;

  /// Who jumps in; random when null.
  final CelebrationGuest? guest;

  /// How long the guest takes to jump in.
  static const Duration guestEntry = Duration(milliseconds: 500);

  static const Duration duration = Duration(milliseconds: 3400);

  /// Taps are ignored this long: toddlers tap fast, and the tap right after
  /// the winning one must not skip the whole party.
  static const Duration tapGuard = Duration(milliseconds: 1200);

  /// The sticker's size on a screen whose shorter side is [shortestSide]:
  /// 200 px, smaller on a phone so the friends stay in view.
  static double stickerSize(double shortestSide) =>
      min(200, max(96, shortestSide * 0.45)).toDouble();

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
  late final CelebrationStyle _style;
  late final CelebrationGuest _guest;
  late final int _seed;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    final random = widget.random ?? Random();
    _style =
        widget.style ??
        CelebrationStyle.values[random.nextInt(CelebrationStyle.values.length)];
    _guest =
        widget.guest ??
        CelebrationGuest.values[random.nextInt(CelebrationGuest.values.length)];
    _seed = random.nextInt(1 << 20);
    _confetti = _style == CelebrationStyle.confetti
        ? List.generate(110, (_) => Confetto.random(random))
        : const [];
    _controller
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) _finish();
      })
      ..forward();
  }

  void _tapped() {
    final elapsed = CelebrationOverlay.duration * _controller.value;
    if (elapsed < CelebrationOverlay.tapGuard) return;
    _finish();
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

  CustomPainter _painter(double t, bool contrast) => switch (_style) {
    CelebrationStyle.confetti => ConfettiPainter(
      _confetti,
      t,
      highContrast: contrast,
    ),
    CelebrationStyle.starBurst => StarBurstPainter(
      t,
      seed: _seed,
      highContrast: contrast,
    ),
    CelebrationStyle.balloons => BalloonsPainter(
      t,
      seed: _seed,
      highContrast: contrast,
    ),
    CelebrationStyle.fireworks => FireworksPainter(
      t,
      seed: _seed,
      highContrast: contrast,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final reduceMotion = reduceMotionOf(context);
    final contrast = highContrastOf(context);
    final screen = MediaQuery.sizeOf(context);
    final sticker = CelebrationOverlay.stickerSize(screen.shortestSide);
    // The friends shrink with the screen too, so they don't cover the
    // sticker on a phone held sideways.
    final friendHeight = min(170.0, screen.height * 0.32);
    final guestCousin = _guest.cousin;
    final guest = guestCousin == null
        ? YakoImage(YakoPose.star, height: friendHeight)
        : CousinView(
            guestCousin,
            height: friendHeight,
            motion: CousinMotion.jump,
            ambient: false,
          );
    final entryEnd =
        CelebrationOverlay.guestEntry.inMicroseconds /
        CelebrationOverlay.duration.inMicroseconds;
    final island = islandOfActivity(widget.activity.id);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _tapped,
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
                // A warm glow behind the sticker, not a grey scrim: the
                // child's picture underneath stays bright.
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: contrast
                        ? const BoxDecoration(color: Color(0xB3000000))
                        : const BoxDecoration(
                            gradient: RadialGradient(
                              radius: 0.75,
                              colors: [
                                Color(0xE6FFFBEA),
                                Color(0x80FFF0C2),
                                Color(0x14FFE7A3),
                              ],
                              stops: [0, 0.45, 1],
                            ),
                          ),
                  ),
                ),
                if (!reduceMotion)
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: CustomPaint(painter: _painter(t, contrast)),
                    ),
                  ),
                Center(
                  child: Transform.scale(
                    scale: reduceMotion ? 1 : pop,
                    child: Transform.rotate(
                      angle: reduceMotion ? 0 : sin(t * pi * 6) * 0.05,
                      child: StickerBadge(
                        activity: widget.activity,
                        color: island?.color ?? widget.friend.color,
                        size: sticker,
                        stars: widget.stars,
                        shine: widget.isNew,
                      ),
                    ),
                  ),
                ),
                // Yako or a cousin jumps in from below.
                PositionedDirectional(
                  bottom: 16,
                  start: 24,
                  child: ExcludeSemantics(
                    child: Transform.translate(
                      offset: Offset(
                        0,
                        reduceMotion
                            ? 0
                            : 260 *
                                  (1 -
                                      Curves.easeOutBack.transform(
                                        (t / entryEnd).clamp(0.0, 1.0),
                                      )),
                      ),
                      child: guest,
                    ),
                  ),
                ),
                PositionedDirectional(
                  bottom: 16,
                  end: 24,
                  child: FriendView(
                    widget.friend,
                    height: friendHeight,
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
    (r.nextDouble() - 0.5) * 1.6,
    -1.0 - r.nextDouble() * 0.65,
    (r.nextDouble() - 0.5) * 20,
    12 + r.nextDouble() * 12,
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
  ConfettiPainter(this.pieces, this.t, {this.highContrast = false});

  final List<Confetto> pieces;
  final double t;

  /// Adds dark outlines so every piece stands out.
  final bool highContrast;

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
      final outline = Paint()
        ..color = const Color(0xFF000000)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;
      if (p.round) {
        canvas.drawCircle(Offset.zero, p.size / 2, paint);
        if (highContrast) canvas.drawCircle(Offset.zero, p.size / 2, outline);
      } else {
        final rect = Rect.fromCenter(
          center: Offset.zero,
          width: p.size,
          height: p.size * 0.5,
        );
        canvas.drawRect(rect, paint);
        if (highContrast) canvas.drawRect(rect, outline);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(ConfettiPainter old) => old.t != t;
}
