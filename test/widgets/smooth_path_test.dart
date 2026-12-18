import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/widgets/smooth_path.dart';

double length(Path p) => p.computeMetrics().fold(0.0, (a, m) => a + m.length);

void main() {
  test('starts and ends on the first and last points', () {
    const pts = [Offset(0, 0), Offset(100, 0), Offset(100, 100)];
    final metric = smoothPath(pts).computeMetrics().single;
    final start = metric.getTangentForOffset(0)!.position;
    final end = metric.getTangentForOffset(metric.length)!.position;
    expect((start - pts.first).distance, lessThan(0.01));
    expect((end - pts.last).distance, lessThan(0.01));
  });

  test('rounds corners instead of drawing a polygon', () {
    const pts = [Offset(0, 0), Offset(100, 0), Offset(100, 100)];
    // The polyline is 200 long; the curve cuts the corner.
    expect(length(smoothPath(pts)), lessThan(195));
    expect(smoothPath(pts).contains(const Offset(99, 1)), isFalse);
  });

  test('maps points and handles short input', () {
    expect(smoothPath(const []).getBounds(), Rect.zero);
    final two = smoothPath(const [
      Offset(0, 0),
      Offset(1, 0),
    ], map: (p) => p * 10);
    expect(length(two), closeTo(10, 0.01));
  });
}
