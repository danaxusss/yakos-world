import 'package:flutter/rendering.dart';

/// One line drawn with a finger.
class Stroke {
  Stroke({required this.color, required this.width, this.eraser = false});

  final Color color;
  final double width;

  /// Rubs out what is under it.
  final bool eraser;
  final List<Offset> points = [];
}

/// The strokes of a drawing, with undo. Clearing can be undone too, so a
/// small child never loses a picture by accident.
class Drawing {
  final List<Stroke> _strokes = [];
  final List<List<Stroke>> _cleared = [];
  final List<_Action> _history = [];
  Stroke? _active;

  List<Stroke> get strokes => List.unmodifiable(_strokes);
  bool get isEmpty => _strokes.isEmpty;
  bool get canUndo => _history.isNotEmpty;

  void start(
    Offset point, {
    required Color color,
    required double width,
    bool eraser = false,
  }) {
    final stroke = Stroke(color: color, width: width, eraser: eraser)
      ..points.add(point);
    _strokes.add(stroke);
    _history.add(_Action.stroke);
    _active = stroke;
  }

  void extend(Offset point) {
    final active = _active;
    if (active == null) return;
    // Skip points that barely moved: smaller drawings, same look.
    if ((active.points.last - point).distance < 1.5) return;
    active.points.add(point);
  }

  void end() => _active = null;

  void clear() {
    if (_strokes.isEmpty) return;
    _active = null;
    _cleared.add(List.of(_strokes));
    _strokes.clear();
    _history.add(_Action.clear);
  }

  void undo() {
    if (_history.isEmpty) return;
    _active = null;
    switch (_history.removeLast()) {
      case _Action.stroke:
        _strokes.removeLast();
      case _Action.clear:
        _strokes.addAll(_cleared.removeLast());
    }
  }
}

enum _Action { stroke, clear }

/// Paints a [Drawing]. Eraser strokes cut through to the paper.
class DrawingPainter extends CustomPainter {
  DrawingPainter(this.drawing, {required this.revision});

  final Drawing drawing;

  /// Changes whenever the drawing changes, so the canvas repaints.
  final int revision;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.saveLayer(Offset.zero & size, Paint());
    for (final stroke in drawing.strokes) {
      final paint = Paint()
        ..color = stroke.color
        ..strokeWidth = stroke.width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke
        ..blendMode = stroke.eraser ? BlendMode.clear : BlendMode.srcOver;
      if (stroke.points.length == 1) {
        canvas.drawCircle(
          stroke.points.first,
          stroke.width / 2,
          paint..style = PaintingStyle.fill,
        );
        continue;
      }
      final path = Path()
        ..moveTo(stroke.points.first.dx, stroke.points.first.dy);
      for (final p in stroke.points.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(DrawingPainter oldDelegate) =>
      oldDelegate.revision != revision || oldDelegate.drawing != drawing;
}
