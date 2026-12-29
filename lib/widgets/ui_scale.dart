import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// Draws the whole app a little bigger on roomy screens, so buttons, cards
/// and words are easy for small children to see and touch.
///
/// Phones keep the normal size, because their screens are already full.
/// Tablets get about 1.2x and large computer screens a little more.
class UiScale extends StatelessWidget {
  const UiScale({super.key, required this.child});

  final Widget child;

  /// How much bigger to draw on a screen of [size]. Based on the short side,
  /// and always leaves at least 500 logical pixels of it, so a roomy screen
  /// never falls back to the compact phone layout.
  static double factorFor(Size size) {
    final short = size.shortestSide;
    if (short <= 500) return 1;
    if (short <= 800) return min(1.2, 1 + (short - 500) / 1100);
    return min(1.6, 1.2 + (short - 800) / 1400);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final size = constraints.biggest;
      final factor = factorFor(size);
      final media = MediaQuery.of(context);
      return FittedBox(
        fit: BoxFit.fill,
        child: SizedBox(
          width: size.width / factor,
          height: size.height / factor,
          child: MediaQuery(
            data: media.copyWith(
              size: size / factor,
              devicePixelRatio: media.devicePixelRatio * factor,
              padding: media.padding / factor,
              viewPadding: media.viewPadding / factor,
              viewInsets: media.viewInsets / factor,
              systemGestureInsets: media.systemGestureInsets / factor,
            ),
            child: child,
          ),
        ),
      );
    },
  );
}
