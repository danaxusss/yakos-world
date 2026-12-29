import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

/// How big the mouse pointer is drawn. [normal] keeps the computer's own
/// pointer; the others replace it with a large bright arrow that small
/// children can follow.
enum PointerSize {
  normal(0),
  big(48),
  bigger(80),
  huge(120);

  const PointerSize(this.height);

  /// Height of the drawn arrow in logical pixels; 0 for the system pointer.
  final double height;

  static PointerSize parse(String? name) =>
      values.asNameMap()[name] ?? PointerSize.normal;

  /// Computers and browsers, where a mouse is expected.
  static bool get supported =>
      kIsWeb ||
      const {
        TargetPlatform.windows,
        TargetPlatform.macOS,
        TargetPlatform.linux,
      }.contains(defaultTargetPlatform);
}

/// Hides the system mouse pointer over [child] and draws a bigger one.
/// Fingers and pens never show a pointer.
class BigPointer extends StatefulWidget {
  const BigPointer({super.key, required this.size, required this.child});

  final PointerSize size;
  final Widget child;

  @override
  State<BigPointer> createState() => _BigPointerState();
}

class _BigPointerState extends State<BigPointer> {
  /// Where the mouse is, or null when it is outside the app.
  final ValueNotifier<Offset?> _position = ValueNotifier(null);

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  void _track(PointerEvent event) {
    if (event.kind == PointerDeviceKind.mouse) {
      _position.value = event.localPosition;
    }
  }

  void _leave(PointerEvent event) {
    if (event.kind == PointerDeviceKind.mouse) _position.value = null;
  }

  @override
  Widget build(BuildContext context) {
    final on = widget.size != PointerSize.normal;
    // The tree keeps the same shape for every size, so changing the setting
    // never rebuilds the app from scratch.
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerHover: _track,
      onPointerDown: _track,
      onPointerMove: _track,
      onPointerUp: _track,
      child: Stack(
        fit: StackFit.expand,
        children: [
          widget.child,
          // On top and not opaque: it wins the cursor over every button
          // below, while hovers and taps still reach them.
          MouseRegion(
            opaque: false,
            hitTestBehavior: HitTestBehavior.translucent,
            cursor: on ? SystemMouseCursors.none : MouseCursor.defer,
            onEnter: _track,
            onExit: _leave,
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  key: const ValueKey('big-pointer'),
                  painter: BigPointerPainter(_position, widget.size),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A yellow arrow with a dark outline and a white edge, so it stands out on
/// every background. The tip is exactly where the mouse points.
class BigPointerPainter extends CustomPainter {
  BigPointerPainter(this.position, this.size) : super(repaint: position);

  final ValueListenable<Offset?> position;
  final PointerSize size;

  /// The arrow, 1 unit high, with its tip at the origin.
  static const List<Offset> _outline = [
    Offset(0, 0),
    Offset(0, 0.84),
    Offset(0.2, 0.66),
    Offset(0.34, 1),
    Offset(0.5, 0.93),
    Offset(0.36, 0.6),
    Offset(0.62, 0.6),
  ];

  @override
  void paint(Canvas canvas, Size _) {
    final at = position.value;
    if (at == null || size == PointerSize.normal) return;
    final h = size.height;
    final arrow = Path()
      ..addPolygon([for (final p in _outline) at + p * h], true);
    Paint stroke(Color color, double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = width * h;
    canvas
      ..drawPath(arrow, stroke(const Color(0xFFFFFFFF), 0.15))
      ..drawPath(arrow, stroke(const Color(0xFF2B2140), 0.08))
      ..drawPath(arrow, Paint()..color = const Color(0xFFFFC928));
  }

  @override
  bool shouldRepaint(BigPointerPainter old) =>
      old.size != size || old.position != position;

  @override
  bool hitTest(Offset position) => false;
}
