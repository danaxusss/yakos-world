import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import '../characters/cousin_life.dart';
import '../characters/cousin_view.dart';
import '../characters/friends.dart';
import 'map_life.dart';
import 'world.dart';

/// The sea with its islands, scrolling sideways. Islands sit high and low
/// along a dotted path; in Arabic the whole map runs right to left.
class WorldMap extends StatelessWidget {
  const WorldMap({
    super.key,
    required this.islands,
    required this.onIslandTap,
    this.islandSize,
  });

  /// Largest island, used when the sea is tall enough.
  static const double maxIslandSize = 150;

  /// Smallest island: its circle stays well above the 72 px touch target.
  static const double minIslandSize = 96;

  /// Island size for a sea [height] high: two staggered rows of islands
  /// (each 1.2 × size tall) must fit without overlapping.
  static double islandSizeFor(double height) =>
      (height / 2.4).clamp(minIslandSize, maxIslandSize).toDouble();

  final List<Island> islands;
  final void Function(Island island) onIslandTap;

  /// Fixed island size; by default it follows the height of the sea.
  final double? islandSize;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final islandSize =
            this.islandSize ?? islandSizeFor(constraints.maxHeight);
        final spacing = islandSize * 1.1;
        final width = spacing * islands.length + islandSize * 0.4;
        final height = max(constraints.maxHeight, islandSize * 2.4);
        return ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF8ED1E6), Color(0xFF4FA6C4)],
              ),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: width,
                height: height,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _PathPainter(
                          count: islands.length,
                          spacing: spacing,
                          islandSize: islandSize,
                          rtl: Directionality.of(context) == TextDirection.rtl,
                        ),
                      ),
                    ),
                    Positioned.fill(child: MapLife(size: Size(width, height))),
                    for (var i = 0; i < islands.length; i++)
                      PositionedDirectional(
                        start: islandSize * 0.2 + spacing * i,
                        top: _islandTop(i, height, islandSize),
                        child: IslandButton(
                          island: islands[i],
                          label: islands[i].name(l10n),
                          size: islandSize,
                          onTap: () => onIslandTap(islands[i]),
                        ),
                      ),
                    // Yako's cousins visit some islands and stroll on the
                    // beach (in front of the island, on the start side).
                    for (final (cousin, i) in _cousinVisits())
                      PositionedDirectional(
                        start:
                            islandSize * 0.2 + spacing * i - islandSize * 0.06,
                        top:
                            _islandTop(i, height, islandSize) +
                            islandSize * 1.2 -
                            _cousinHeight(islandSize) * 1.25 -
                            2,
                        child: WanderingCousin(
                          cousin,
                          height: _cousinHeight(islandSize),
                          range: islandSize * 0.22,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  double _cousinHeight(double islandSize) => max(76, islandSize * 0.52);

  /// Which island each cousin visits: every other island from the second,
  /// so they spread over the map without crowding the friends.
  List<(Cousin, int)> _cousinVisits() => [
    for (var c = 0; c < Cousin.values.length; c++)
      if (1 + c * 2 < islands.length) (Cousin.values[c], 1 + c * 2),
  ];

  double _islandTop(int i, double height, double islandSize) {
    final free = height - islandSize * 1.2;
    return i.isEven ? free * 0.15 : free * 0.85;
  }
}

class _PathPainter extends CustomPainter {
  _PathPainter({
    required this.count,
    required this.spacing,
    required this.islandSize,
    required this.rtl,
  });

  final int count;
  final double spacing;
  final double islandSize;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final free = size.height - islandSize * 1.2;
    Offset centre(int i) {
      final x = islandSize * 0.2 + spacing * i + islandSize / 2;
      final y = (i.isEven ? free * 0.15 : free * 0.85) + islandSize * 0.6;
      return Offset(rtl ? size.width - x : x, y);
    }

    final paint = Paint()
      ..color = const Color(0xCCFFFFFF)
      ..style = PaintingStyle.fill;
    for (var i = 0; i < count - 1; i++) {
      final a = centre(i);
      final b = centre(i + 1);
      const dots = 7;
      for (var d = 1; d < dots; d++) {
        canvas.drawCircle(Offset.lerp(a, b, d / dots)!, 4, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_PathPainter old) =>
      old.count != count || old.rtl != rtl || old.spacing != spacing;
}

/// A tappable island: a sandy beach with a big coloured sign. Islands that are
/// not ready yet sleep under a cloud.
class IslandButton extends StatefulWidget {
  const IslandButton({
    super.key,
    required this.island,
    required this.label,
    required this.size,
    required this.onTap,
  });

  final Island island;
  final String label;
  final double size;
  final VoidCallback onTap;

  @override
  State<IslandButton> createState() => _IslandButtonState();
}

class _IslandButtonState extends State<IslandButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bounce = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 350),
  );

  @override
  void dispose() {
    _bounce.dispose();
    super.dispose();
  }

  void _tap() {
    _bounce.forward(from: 0);
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final open = widget.island.isOpen;
    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        onTap: _tap,
        child: AnimatedBuilder(
          animation: _bounce,
          builder: (context, child) {
            final t = _bounce.value;
            // Open islands hop; sleeping islands sway gently.
            return open
                ? Transform.translate(
                    offset: Offset(0, -sin(t * pi) * 14),
                    child: child,
                  )
                : Transform.rotate(angle: sin(t * pi * 3) * 0.06, child: child);
          },
          child: Opacity(
            opacity: open ? 1 : 0.6,
            child: SizedBox(
              width: size,
              height: size * 1.2,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.topCenter,
                children: [
                  Positioned.fill(
                    child: Image.asset(
                      islandPicture(widget.island.id),
                      fit: BoxFit.contain,
                      alignment: Alignment.bottomCenter,
                      excludeFromSemantics: true,
                      errorBuilder: (_, _, _) =>
                          _DrawnIsland(island: widget.island, size: size),
                    ),
                  ),
                  // The island's friend peeks out from the beach.
                  PositionedDirectional(
                    bottom: size * 0.02,
                    end: -size * 0.08,
                    child: ExcludeSemantics(
                      child: FriendView(
                        widget.island.friend,
                        height: size * 0.42,
                      ),
                    ),
                  ),
                  if (!open)
                    PositionedDirectional(
                      top: 0,
                      end: 0,
                      child: Icon(
                        Icons.cloud_rounded,
                        color: Colors.white,
                        size: size * 0.38,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The painted island used until its illustration is bundled: a sandy beach
/// with a big coloured sign.
class _DrawnIsland extends StatelessWidget {
  const _DrawnIsland({required this.island, required this.size});

  final Island island;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        Positioned(
          bottom: 0,
          child: Container(
            width: size,
            height: size * 0.45,
            decoration: BoxDecoration(
              color: const Color(0xFFF2D9A0),
              borderRadius: BorderRadius.all(
                Radius.elliptical(size / 2, size * 0.225),
              ),
              border: Border.all(
                color: const Color(0xFFE6C47F),
                width: 4,
              ),
            ),
          ),
        ),
        Container(
          width: size * 0.78,
          height: size * 0.78,
          decoration: BoxDecoration(
            color: island.color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 5),
            boxShadow: const [
              BoxShadow(blurRadius: 6, color: Color(0x33000000)),
            ],
          ),
          child: Icon(
            island.icon,
            color: Colors.white,
            size: size * 0.45,
          ),
        ),
      ],
    );
  }
}
