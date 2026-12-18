import 'dart:ui';

/// A smooth path through [points]: each corner is replaced by a quadratic
/// curve that runs through the midpoints of its two segments, so a fast
/// finger stroke (few, far-apart points) reads as a curve, not a polygon.
/// The path still starts at the first point and ends at the last one.
///
/// [map] converts each point (e.g. from normalised 0..1 to pixels).
Path smoothPath(List<Offset> points, {Offset Function(Offset)? map}) {
  final path = Path();
  if (points.isEmpty) return path;
  final pts = map == null ? points : [for (final p in points) map(p)];
  path.moveTo(pts.first.dx, pts.first.dy);
  if (pts.length == 1) return path;
  if (pts.length == 2) {
    path.lineTo(pts.last.dx, pts.last.dy);
    return path;
  }
  final firstMid = (pts[0] + pts[1]) / 2;
  path.lineTo(firstMid.dx, firstMid.dy);
  for (var i = 1; i < pts.length - 1; i++) {
    final mid = (pts[i] + pts[i + 1]) / 2;
    path.quadraticBezierTo(pts[i].dx, pts[i].dy, mid.dx, mid.dy);
  }
  path.lineTo(pts.last.dx, pts.last.dy);
  return path;
}
