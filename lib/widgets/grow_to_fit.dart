import 'package:material_ui/material_ui.dart';

/// Makes a group of cards as big as the free space allows, up to [maxScale]
/// times their own size, so games use a tablet or computer screen instead of
/// leaving small cards in a sea of empty space. A group too big for the space
/// shrinks to fit, so nothing is ever cut off.
class GrowToFit extends StatelessWidget {
  const GrowToFit({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.maxScale = 1.8,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double maxScale;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: LayoutBuilder(
        builder: (context, box) => FittedBox(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: box.maxWidth / maxScale,
              maxWidth: box.maxWidth,
              minHeight: box.maxHeight / maxScale,
            ),
            child: Center(widthFactor: 1, heightFactor: 1, child: child),
          ),
        ),
      ),
    );
  }
}
