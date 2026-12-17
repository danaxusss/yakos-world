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
