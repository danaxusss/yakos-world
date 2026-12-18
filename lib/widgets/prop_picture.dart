import 'package:material_ui/material_ui.dart';

/// Path of an illustrated prop in `assets/pictures/props/`.
String propPath(String name) => 'assets/pictures/props/$name.png';

/// An illustrated prop (a drum, a bush) with its code drawing as fallback,
/// so the game still looks right if the picture is missing. [child] is
/// drawn on top.
class PropPicture extends StatelessWidget {
  const PropPicture({
    super.key,
    required this.asset,
    required this.fallback,
    this.fit = BoxFit.contain,
    this.child,
  });

  final String asset;
  final CustomPainter fallback;
  final BoxFit fit;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final extra = child;
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          asset,
          fit: fit,
          filterQuality: FilterQuality.medium,
          excludeFromSemantics: true,
          errorBuilder: (_, _, _) => CustomPaint(painter: fallback),
        ),
        ?extra,
      ],
    );
  }
}
