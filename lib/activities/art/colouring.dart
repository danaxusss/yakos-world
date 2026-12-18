import 'dart:math';

import 'package:flutter/rendering.dart';

/// One part of a colouring page that fills with one tap. A region may be
/// made of several pieces (all the sun's rays are one region).
class ColouringRegion {
  const ColouringRegion(this.id, this.path);

  final String id;

  /// In page units: the page is [ColouringPage.size] units square.
  final Path path;
}

/// A simple outline picture split into regions. Regions later in the list
/// are drawn on top and are hit first.
class ColouringPage {
  const ColouringPage({required this.id, required this.regions, this.details});

  /// Width and height of a page, in page units.
  static const double size = 100;

  final String id;
  final List<ColouringRegion> regions;

  /// Lines drawn on top that are not filled (eyes, a smile).
  final Path? details;

  /// The region under [point] (in page units), or null for the paper.
  ColouringRegion? regionAt(Offset point) {
    for (final region in regions.reversed) {
      if (region.path.contains(point)) return region;
    }
    return null;
  }
}

/// What the child has coloured on one page. Nothing is wrong; the page is
/// finished once every region has a colour.
class ColouringSession {
  ColouringSession(this.page);

  final ColouringPage page;
  final Map<String, Color> _fills = {};

  Map<String, Color> get fills => Map.unmodifiable(_fills);
  Color? fillOf(String regionId) => _fills[regionId];
  int get filledCount => _fills.length;
  bool get isComplete => _fills.length == page.regions.length;

  /// Colours the region under [point]. Returns the region, or null if the
  /// tap was on the paper.
  ColouringRegion? tap(Offset point, Color color) {
    final region = page.regionAt(point);
    if (region != null) _fills[region.id] = color;
    return region;
  }

  void clear() => _fills.clear();
}

Path _circle(double x, double y, double r) =>
    Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: r));

Path _poly(List<Offset> points) => Path()..addPolygon(points, true);

Path _petal(Offset centre, double angle, double length, double width) {
  final tip = centre + Offset(cos(angle), sin(angle)) * length;
  final mid = centre + Offset(cos(angle), sin(angle)) * (length * 0.55);
  final side = Offset(-sin(angle), cos(angle)) * width;
  return Path()
    ..moveTo(centre.dx, centre.dy)
    ..quadraticBezierTo(
      mid.dx + side.dx * 1.6,
      mid.dy + side.dy * 1.6,
      tip.dx,
      tip.dy,
    )
    ..quadraticBezierTo(
      mid.dx - side.dx * 1.6,
      mid.dy - side.dy * 1.6,
      centre.dx,
      centre.dy,
    )
    ..close();
}

/// A house with a roof, a door, a window and a sun in the corner.
ColouringPage _house() => ColouringPage(
  id: 'house',
  regions: [
    ColouringRegion('sun', _circle(84, 16, 10)),
    ColouringRegion(
      'wall',
      Path()..addRect(const Rect.fromLTRB(20, 45, 80, 90)),
    ),
    ColouringRegion(
      'roof',
      // The roof sits right on the wall top: one shared line.
      _poly(const [Offset(12, 45), Offset(50, 12), Offset(88, 45)]),
    ),
    ColouringRegion(
      'door',
      Path()..addRect(const Rect.fromLTRB(42, 64, 58, 90)),
    ),
    ColouringRegion(
      'window',
      Path()
        ..addRect(const Rect.fromLTRB(25, 54, 37, 66))
        ..addRect(const Rect.fromLTRB(63, 54, 75, 66)),
    ),
  ],
  details: Path()
    ..moveTo(31, 54)
    ..lineTo(31, 66)
    ..moveTo(25, 60)
    ..lineTo(37, 60)
    ..moveTo(69, 54)
    ..lineTo(69, 66)
    ..moveTo(63, 60)
    ..lineTo(75, 60)
    ..addOval(Rect.fromCircle(center: const Offset(54, 78), radius: 1.2)),
);

/// A round fish with a tail, a fin and bubbles.
ColouringPage _fish() => ColouringPage(
  id: 'fish',
  regions: [
    ColouringRegion(
      'bubbles',
      _circle(86, 20, 5)
        ..addOval(Rect.fromCircle(center: const Offset(78, 8), radius: 3.5)),
    ),
    ColouringRegion(
      'tail',
      _poly(const [Offset(20, 50), Offset(4, 32), Offset(4, 68)]),
    ),
    ColouringRegion(
      'body',
      Path()..addOval(const Rect.fromLTRB(16, 30, 80, 70)),
    ),
    ColouringRegion(
      'fin',
      _poly(const [Offset(40, 48), Offset(54, 40), Offset(52, 58)]),
    ),
    ColouringRegion('eye', _circle(66, 45, 5)),
  ],
  details: Path()
    ..addOval(Rect.fromCircle(center: const Offset(67, 45), radius: 1.8))
    // The smile stays inside the body.
    ..moveTo(67, 57)
    ..quadraticBezierTo(71, 61, 75, 55),
);

/// A flower: petals, a middle, a stem and two leaves.
ColouringPage _flower() {
  const centre = Offset(50, 36);
  final petals = Path();
  for (var i = 0; i < 6; i++) {
    petals.addPath(_petal(centre, -pi / 2 + i * pi / 3, 26, 6), Offset.zero);
  }
  return ColouringPage(
    id: 'flower',
    regions: [
      ColouringRegion(
        'stem',
        Path()..addRect(const Rect.fromLTRB(47.5, 50, 52.5, 96)),
      ),
      ColouringRegion(
        'leaves',
        _petal(const Offset(50, 80), -pi * 0.85, 22, 5)..addPath(
          _petal(const Offset(50, 72), -pi * 0.15, 22, 5),
          Offset.zero,
        ),
      ),
      ColouringRegion('petals', petals),
      ColouringRegion('middle', _circle(50, 36, 9)),
    ],
  );
}

/// A smiling sun with rays.
ColouringPage _sun() {
  const c = Offset(50, 50);
  final rays = Path();
  for (var i = 0; i < 8; i++) {
    final a = i * pi / 4;
    Offset at(double angle, double r) => c + Offset(cos(angle), sin(angle)) * r;
    rays.addPolygon([at(a - 0.18, 28), at(a, 46), at(a + 0.18, 28)], true);
  }
  return ColouringPage(
    id: 'sun',
    regions: [
      ColouringRegion('rays', rays),
      ColouringRegion('face', _circle(50, 50, 28)),
      ColouringRegion(
        'cheeks',
        _circle(36, 56, 4)
          ..addOval(Rect.fromCircle(center: const Offset(64, 56), radius: 4)),
      ),
    ],
    details: Path()
      ..addOval(Rect.fromCircle(center: const Offset(41, 44), radius: 2.2))
      ..addOval(Rect.fromCircle(center: const Offset(59, 44), radius: 2.2))
      ..moveTo(40, 58)
      ..quadraticBezierTo(50, 68, 60, 58),
  );
}

/// A butterfly: big wings, small wings, spots and a body.
ColouringPage _butterfly() => ColouringPage(
  id: 'butterfly',
  regions: [
    ColouringRegion(
      'top_wings',
      Path()
        ..addOval(const Rect.fromLTRB(10, 14, 50, 52))
        ..addOval(const Rect.fromLTRB(50, 14, 90, 52)),
    ),
    ColouringRegion(
      'bottom_wings',
      Path()
        ..addOval(const Rect.fromLTRB(18, 48, 50, 82))
        ..addOval(const Rect.fromLTRB(50, 48, 82, 82)),
    ),
    ColouringRegion(
      'spots',
      _circle(30, 33, 6)
        ..addOval(Rect.fromCircle(center: const Offset(70, 33), radius: 6))
        ..addOval(Rect.fromCircle(center: const Offset(34, 65), radius: 4))
        ..addOval(Rect.fromCircle(center: const Offset(66, 65), radius: 4)),
    ),
    ColouringRegion(
      'body',
      Path()..addRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTRB(46, 22, 54, 84),
          const Radius.circular(4),
        ),
      ),
    ),
  ],
  details: Path()
    ..moveTo(48, 23)
    ..quadraticBezierTo(42, 12, 38, 8)
    ..moveTo(52, 23)
    ..quadraticBezierTo(58, 12, 62, 8),
);

/// The colouring book, in the order the pages are shown.
final List<ColouringPage> colouringPages = [
  _house(),
  _fish(),
  _flower(),
  _sun(),
  _butterfly(),
];
