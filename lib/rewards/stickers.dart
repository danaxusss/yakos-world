import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../world/world.dart';

/// The activity with [id] on any island, or null.
ActivityEntry? activityById(String id) {
  for (final island in worldIslands) {
    for (final activity in island.activities) {
      if (activity.id == id) return activity;
    }
  }
  return null;
}

/// The island that holds the activity with [id], or null.
Island? islandOfActivity(String id) {
  for (final island in worldIslands) {
    if (island.activities.any((a) => a.id == id)) return island;
  }
  return null;
}

/// The sticker's illustrated frame.
const String stickerFrame = 'assets/pictures/stickers/sticker_frame.png';

/// The illustrated sticker of the activity with [activityId].
String stickerPicture(String activityId) =>
    'assets/pictures/stickers/games/$activityId.png';

const ColorFilter _none = ColorFilter.mode(Color(0x00000000), BlendMode.dst);

/// Greyscale for stickers not earned yet.
const ColorFilter _grey = ColorFilter.matrix(<double>[
  0.33, 0.33, 0.33, 0, 40, //
  0.33, 0.33, 0.33, 0, 40,
  0.33, 0.33, 0.33, 0, 40,
  0, 0, 0, 0.6, 0,
]);

/// An activity's sticker: its icon on a round badge in the island's colour,
/// with a star rim. Locked stickers are a soft grey shadow.
class StickerBadge extends StatelessWidget {
  const StickerBadge({
    super.key,
    required this.activity,
    required this.color,
    this.size = 120,
    this.stars = 1,
    this.locked = false,
    this.shine = false,
  });

  final ActivityEntry activity;
  final Color color;
  final double size;

  /// Little stars under the badge: how often the game was finished.
  final int stars;
  final bool locked;

  /// A glow around a sticker that was just earned for the first time.
  final bool shine;

  @override
  Widget build(BuildContext context) {
    final fill = locked ? const Color(0xFFD9D4CA) : color;
    return SizedBox(
      width: size,
      height: size * 1.18,
      child: Column(
        children: [
          SizedBox.square(
            dimension: size,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (shine)
                  Container(
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(color: Color(0x88FFF3B0), blurRadius: 24),
                      ],
                    ),
                  ),
                // The illustrated frame (grey while locked), or a painted
                // rim if the picture is missing.
                ColorFiltered(
                  colorFilter: locked ? _grey : _none,
                  child: Image.asset(
                    stickerFrame,
                    width: size,
                    height: size,
                    fit: BoxFit.contain,
                    excludeFromSemantics: true,
                    errorBuilder: (_, _, _) => CustomPaint(
                      size: Size.square(size),
                      painter: _StarRimPainter(
                        locked
                            ? const Color(0xFFC7C0B3)
                            : const Color(0xFFE8B931),
                      ),
                    ),
                  ),
                ),
                // The game's own illustrated sticker, or its icon on a
                // coloured disc if the picture is missing.
                ColorFiltered(
                  colorFilter: locked ? _grey : _none,
                  child: Image.asset(
                    stickerPicture(activity.id),
                    width: size * 0.74,
                    height: size * 0.74,
                    fit: BoxFit.contain,
                    excludeFromSemantics: true,
                    errorBuilder: (_, _, _) => Container(
                      width: size * 0.62,
                      height: size * 0.62,
                      decoration: BoxDecoration(
                        color: fill,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Icon(
                          activity.icon,
                          size: size * 0.36,
                          color: locked
                              ? const Color(0xFFB5AE9F)
                              : Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (!locked && stars > 0)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < stars; i++)
                  Icon(
                    Icons.star_rounded,
                    size: size * 0.16,
                    color: const Color(0xFFE8B931),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _StarRimPainter extends CustomPainter {
  _StarRimPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    // A scalloped rim: 12 points around the badge.
    final path = Path();
    const points = 12;
    for (var i = 0; i <= points * 2; i++) {
      final a = -pi / 2 + pi * i / points;
      final radius = i.isEven ? r : r * 0.86;
      final p = c + Offset(cos(a) * radius, sin(a) * radius);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_StarRimPainter old) => old.color != color;
}
