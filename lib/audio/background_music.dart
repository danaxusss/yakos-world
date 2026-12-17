import 'package:flutter/widgets.dart';

import '../app/app_services.dart';

/// Plays the background loop while [child]'s screen is on top, and pauses it
/// while an activity (with its own voice and sounds) or the parent area
/// covers it, or the app goes to the background.
class BackgroundMusic extends StatefulWidget {
  const BackgroundMusic({super.key, required this.child});

  final Widget child;

  @override
  State<BackgroundMusic> createState() => _BackgroundMusicState();
}

class _BackgroundMusicState extends State<BackgroundMusic>
    with WidgetsBindingObserver {
  AppServices? _services;
  bool _onTop = true;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _services = AppServices.maybeOf(context);
    _onTop = ModalRoute.of(context)?.isCurrent ?? true;
    _update();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _update();
  }

  void _update() {
    final sounds = _services?.sounds;
    if (sounds == null) return;
    if (_onTop && _foreground) {
      sounds.startMusic();
    } else {
      sounds.stopMusic();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _services?.sounds.stopMusic();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
