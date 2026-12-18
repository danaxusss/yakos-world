import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'story_pack.dart';

// Placeholder pictures for stories, painted in code until the illustrator's
// art arrives. A PNG at `assets/pictures/stories/<key>.png` can replace any
// of them later: switch the pack's `obj:<key>` to `pictures/stories/<key>`.

/// A painted story object: an icon, or a small painter.
class StoryObject {
  const StoryObject.icon(IconData this.icon, this.color) : painter = null;
  const StoryObject.painted(this.painter, this.color) : icon = null;

  final IconData? icon;
  final void Function(Canvas canvas, Size size, Color color)? painter;
  final Color color;
}

const Color _red = Color(0xFFD64541);
const Color _leaf = Color(0xFF5DBB63);
const Color _brown = Color(0xFF6B4A2E);
const Color _gold = Color(0xFFE8B931);

void _apple(Canvas canvas, Size size, Color color) {
  final s = size.shortestSide;
  final c = size.center(Offset.zero);
  canvas.drawCircle(
    c + Offset(-s * 0.13, s * 0.05),
    s * 0.3,
    Paint()..color = color,
  );
  canvas.drawCircle(
    c + Offset(s * 0.13, s * 0.05),
    s * 0.3,
    Paint()..color = color,
  );
  canvas.drawLine(
    c + Offset(0, -s * 0.2),
    c + Offset(s * 0.04, -s * 0.38),
    Paint()
      ..color = _brown
      ..strokeWidth = s * 0.05
      ..strokeCap = StrokeCap.round,
  );
  canvas.drawOval(
    Rect.fromCenter(
      center: c + Offset(s * 0.16, -s * 0.32),
      width: s * 0.22,
      height: s * 0.11,
    ),
    Paint()..color = _leaf,
  );
}

void _appleSlice(Canvas canvas, Size size, Color color) {
  final s = size.shortestSide;
  final c = size.center(Offset.zero) + Offset(0, -s * 0.1);
  final rect = Rect.fromCircle(center: c, radius: s * 0.38);
  canvas.drawArc(rect, 0, pi, true, Paint()..color = color);
  canvas.drawArc(
    rect.deflate(s * 0.05),
    0,
    pi,
    true,
    Paint()..color = const Color(0xFFFFF4D6),
  );
  final seed = Paint()..color = _brown;
  canvas.drawCircle(c + Offset(-s * 0.08, s * 0.12), s * 0.035, seed);
  canvas.drawCircle(c + Offset(s * 0.08, s * 0.12), s * 0.035, seed);
}

void _lantern(Canvas canvas, Size size, Color color) {
  final s = size.shortestSide;
  final c = size.center(Offset.zero);
  final frame = Paint()..color = _brown;
  // Ring, cap, glowing body and base of a fanous.
  canvas.drawCircle(
    c + Offset(0, -s * 0.4),
    s * 0.06,
    Paint()
      ..color = _brown
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.03,
  );
  final cap = Path()
    ..moveTo(c.dx - s * 0.2, c.dy - s * 0.22)
    ..lineTo(c.dx, c.dy - s * 0.36)
    ..lineTo(c.dx + s * 0.2, c.dy - s * 0.22)
    ..close();
  canvas.drawPath(cap, frame);
  final body = RRect.fromRectAndRadius(
    Rect.fromCenter(center: c, width: s * 0.36, height: s * 0.44),
    Radius.circular(s * 0.06),
  );
  canvas.drawRRect(body, Paint()..color = color);
  canvas.drawRRect(
    body,
    Paint()
      ..color = _brown
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.03,
  );
  canvas.drawLine(
    c + Offset(0, -s * 0.22),
    c + Offset(0, s * 0.22),
    Paint()
      ..color = _brown
      ..strokeWidth = s * 0.02,
  );
  canvas.drawRect(
    Rect.fromCenter(
      center: c + Offset(0, s * 0.27),
      width: s * 0.28,
      height: s * 0.08,
    ),
    frame,
  );
}

/// Painted objects by key (`obj:<key>` in a pack).
const Map<String, StoryObject> storyObjects = {
  'apple': StoryObject.painted(_apple, _red),
  'apple_slice': StoryObject.painted(_appleSlice, _red),
  'lantern': StoryObject.painted(_lantern, _gold),
  'ball': StoryObject.icon(Icons.sports_soccer_rounded, Color(0xFF3D3227)),
  'blocks': StoryObject.icon(Icons.widgets_rounded, Color(0xFF2B9BC4)),
  'car': StoryObject.icon(Icons.directions_car_filled_rounded, _red),
  'teddy': StoryObject.icon(Icons.pets_rounded, Color(0xFF94694A)),
  'puzzle': StoryObject.icon(Icons.extension_rounded, Color(0xFF8E6BC7)),
  'robot': StoryObject.icon(Icons.smart_toy_rounded, Color(0xFF6B5CA5)),
  'book_red': StoryObject.icon(Icons.menu_book_rounded, _red),
  'book_blue': StoryObject.icon(Icons.menu_book_rounded, Color(0xFF2B7A9B)),
  'book_green': StoryObject.icon(Icons.menu_book_rounded, Color(0xFF3E8E5E)),
};

/// Draws a story picture: a PNG, or a painted object.
class StoryPictureView extends StatelessWidget {
  const StoryPictureView(this.picture, {super.key, required this.size});

  final StoryPicture picture;
  final double size;

  @override
  Widget build(BuildContext context) {
    final asset = picture.asset;
    if (asset != null) {
      return Image.asset(
        asset,
        width: size,
        height: size,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
      );
    }
    final object = storyObjects[picture.objectKey];
    if (object == null) {
      return Icon(Icons.help_rounded, size: size * 0.8);
    }
    final icon = object.icon;
    if (icon != null) {
      return SizedBox.square(
        dimension: size,
        child: Icon(icon, size: size * 0.85, color: object.color),
      );
    }
    return CustomPaint(
      size: Size.square(size),
      painter: _ObjectPainter(object),
    );
  }
}

class _ObjectPainter extends CustomPainter {
  _ObjectPainter(this.object);

  final StoryObject object;

  @override
  void paint(Canvas canvas, Size size) =>
      object.painter!(canvas, size, object.color);

  @override
  bool shouldRepaint(_ObjectPainter old) => old.object != object;
}

/// A painted page background: sky, ground and a few touches.
class StoryScene {
  const StoryScene(this.sky, this.ground, {this.night = false, this.sun});

  final List<Color> sky;
  final Color ground;
  final bool night;

  /// Colour of a low sun, if any.
  final Color? sun;
}

/// Backgrounds by key (a page's `scene`).
const Map<String, StoryScene> storyScenes = {
  'garden': StoryScene(
    [Color(0xFFBFE6F2), Color(0xFFE8F6EA)],
    Color(0xFF9CCB7A),
    sun: Color(0xFFFFE08A),
  ),
  'park': StoryScene(
    [Color(0xFF8ED1E6), Color(0xFFDDF2F7)],
    Color(0xFF7DBB5C),
    sun: Color(0xFFFFE08A),
  ),
  'home': StoryScene([Color(0xFFF8E3C4), Color(0xFFF6EBDA)], Color(0xFFD9A86C)),
  'dusk': StoryScene(
    [Color(0xFFF2A86F), Color(0xFFF8D9A8)],
    Color(0xFFC98E5A),
    sun: Color(0xFFFF8A4C),
  ),
  'night': StoryScene(
    [Color(0xFF1F2D5C), Color(0xFF3B4C86)],
    Color(0xFF2F3A5E),
    night: true,
  ),
};

/// The background of a page.
class StoryBackground extends StatelessWidget {
  const StoryBackground(this.scene, {super.key});

  final String scene;

  @override
  Widget build(BuildContext context) {
    final painted = CustomPaint(
      painter: _ScenePainter(storyScenes[scene] ?? storyScenes['garden']!),
      child: const SizedBox.expand(),
    );
    // The illustrated scene; the painted one is the fallback (and shows
    // while the picture decodes).
    return Image.asset(
      storyScenePicture(scene),
      fit: BoxFit.cover,
      alignment: Alignment.bottomCenter,
      width: double.infinity,
      height: double.infinity,
      excludeFromSemantics: true,
      gaplessPlayback: true,
      frameBuilder: (context, child, frame, sync) =>
          frame == null && !sync ? painted : child,
      errorBuilder: (context, error, stack) => painted,
    );
  }
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.scene);

  final StoryScene scene;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: scene.sky,
        ).createShader(rect),
    );
    final sun = scene.sun;
    if (sun != null) {
      canvas.drawCircle(
        Offset(size.width * 0.85, size.height * 0.18),
        size.shortestSide * 0.09,
        Paint()..color = sun,
      );
    }
    if (scene.night) {
      final star = Paint()..color = const Color(0xFFFFF3B0);
      final random = Random(7);
      for (var i = 0; i < 24; i++) {
        canvas.drawCircle(
          Offset(
            random.nextDouble() * size.width,
            random.nextDouble() * size.height * 0.55,
          ),
          1.5 + random.nextDouble() * 2,
          star,
        );
      }
      // A crescent moon.
      final m = Offset(size.width * 0.85, size.height * 0.18);
      final r = size.shortestSide * 0.08;
      final moon = Path()
        ..addOval(Rect.fromCircle(center: m, radius: r))
        ..addOval(
          Rect.fromCircle(
            center: m + Offset(r * 0.45, -r * 0.2),
            radius: r * 0.85,
          ),
        )
        ..fillType = PathFillType.evenOdd;
      canvas.save();
      canvas.clipPath(Path()..addOval(Rect.fromCircle(center: m, radius: r)));
      canvas.drawPath(moon, Paint()..color = const Color(0xFFFFE9A0));
      canvas.restore();
    }
    final ground = Rect.fromLTWH(
      -size.width * 0.1,
      size.height * 0.72,
      size.width * 1.2,
      size.height * 0.6,
    );
    canvas.drawOval(ground, Paint()..color = scene.ground);
  }

  @override
  bool shouldRepaint(_ScenePainter old) => old.scene != scene;
}
