import 'package:material_ui/material_ui.dart';

import '../audio/sounds.dart';
import 'app_services.dart';

/// Every new screen grows softly out of the middle while fading in, like
/// stepping onto an island. Only a fade when the device asks for less motion.
class YakoPageTransitionsBuilder extends PageTransitionsBuilder {
  const YakoPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final fade = CurvedAnimation(parent: animation, curve: Curves.easeOut);
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return FadeTransition(opacity: fade, child: child);
    }
    final grow = Tween<double>(begin: 0.9, end: 1).animate(
      CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeIn,
      ),
    );
    // The screen underneath shrinks back a little.
    final recede = Tween<double>(begin: 1, end: 0.96).animate(
      CurvedAnimation(parent: secondaryAnimation, curve: Curves.easeOut),
    );
    return ScaleTransition(
      scale: recede,
      child: FadeTransition(
        opacity: fade,
        child: ScaleTransition(scale: grow, child: child),
      ),
    );
  }
}

/// The same transition on every platform.
final PageTransitionsTheme yakoPageTransitions = PageTransitionsTheme(
  builders: {
    for (final platform in TargetPlatform.values)
      platform: const YakoPageTransitionsBuilder(),
  },
);

/// Plays a soft whoosh whenever a screen opens or closes.
class WhooshObserver extends NavigatorObserver {
  void _whoosh() {
    final context = navigator?.context;
    if (context == null || !context.mounted) return;
    AppServices.maybeOf(context)?.sounds.play(Sfx.whoosh);
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    // The first screen appears without a whoosh; dialogs stay quiet.
    if (previousRoute != null && route is PageRoute) _whoosh();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PageRoute) _whoosh();
  }
}

/// Opening an island: the island's colour washes over the screen in a
/// growing circle and the island appears inside it, as if Yako sailed in.
/// 550 ms; only a fade when the device asks for less motion.
class IslandRoute<T> extends PageRouteBuilder<T> {
  IslandRoute({required WidgetBuilder builder, required Color color})
    : super(
        transitionDuration: duration,
        reverseTransitionDuration: const Duration(milliseconds: 320),
        pageBuilder: (context, _, _) => builder(context),
        transitionsBuilder: (context, animation, _, child) =>
            IslandReveal(animation: animation, color: color, child: child),
      );

  static const Duration duration = Duration(milliseconds: 550);
}

/// The transition of [IslandRoute].
class IslandReveal extends StatelessWidget {
  const IslandReveal({
    super.key,
    required this.animation,
    required this.color,
    required this.child,
  });

  final Animation<double> animation;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return FadeTransition(opacity: animation, child: child);
    }
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final t = animation.value;
        if (t >= 1) return child!;
        final grow = Curves.easeOutCubic.transform(t);
        // The colour wash fades as the island shows through.
        final wash = (1 - Curves.easeIn.transform(t)).clamp(0.0, 1.0);
        return ClipPath(
          clipper: _CircleClipper(grow),
          child: Stack(
            fit: StackFit.passthrough,
            children: [
              Transform.scale(scale: 0.92 + 0.08 * grow, child: child),
              Positioned.fill(
                child: IgnorePointer(
                  child: ColoredBox(color: color.withValues(alpha: wash)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CircleClipper extends CustomClipper<Path> {
  _CircleClipper(this.t);

  final double t;

  @override
  Path getClip(Size size) {
    final centre = size.center(Offset.zero);
    final radius = size.longestSide * 0.75 * t;
    return Path()..addOval(Rect.fromCircle(center: centre, radius: radius));
  }

  @override
  bool shouldReclip(_CircleClipper old) => old.t != t;
}
