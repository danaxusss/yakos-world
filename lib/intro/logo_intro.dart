import 'dart:async';

import 'package:flutter/widgets.dart';

import '../app/app_services.dart';
import '../audio/sounds.dart';
import '../audio/voice.dart';
import '../l10n/generated/app_localizations.dart';
import '../parent/kid_lock.dart';
import 'logo_stage.dart';

/// Plays the logo animation once with its jingle and the app's name, then
/// calls [onDone]. A tap skips it. With "less motion" the finished logo is
/// shown for a moment instead.
class LogoIntro extends StatefulWidget {
  const LogoIntro({super.key, required this.onDone});

  final VoidCallback onDone;

  static const Duration length = Duration(milliseconds: 4200);

  /// Yako has arrived: say the name of the app.
  static const double nameAt = 2.4;

  /// How long the still logo stays with "less motion".
  static const Duration still = Duration(milliseconds: 2000);

  @override
  State<LogoIntro> createState() => _LogoIntroState();
}

class _LogoIntroState extends State<LogoIntro>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: LogoIntro.length,
    upperBound: LogoIntro.length.inMilliseconds / 1000,
  )..addListener(_onTick);
  AppServices? _services;
  Timer? _stillTimer;
  bool _started = false;
  bool _still = false;
  bool _named = false;
  bool _done = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _services = AppServices.maybeOf(context);
    if (_started) return;
    _started = true;
    _still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _start();
  }

  Future<void> _start() async {
    if (_still) {
      _stillTimer = Timer(LogoIntro.still, _finish);
      _sayName();
      return;
    }
    // Slow devices: start with the pictures ready, but never wait for long.
    await Future.any([
      Future.wait([
        for (final part in LogoStage.parts)
          precacheImage(AssetImage(part.asset), context),
      ]),
      Future<void>.delayed(const Duration(milliseconds: 1500)),
    ]);
    if (!mounted || _done) return;
    _services?.sounds.play(Sfx.intro);
    unawaited(_clock.forward().whenComplete(_finish));
  }

  void _onTick() {
    if (_clock.value >= LogoIntro.nameAt) _sayName();
  }

  void _sayName() {
    if (_named) return;
    _named = true;
    final language = Localizations.localeOf(context).languageCode;
    _services?.voice.say(
      Utterance(
        AppLocalizations.of(context).appTitle,
        clips: ['assets/audio/$language/ui/appTitle.mp3'],
      ),
      language: language,
    );
  }

  void _finish() {
    if (_done || !mounted) return;
    _done = true;
    widget.onDone();
  }

  void _skip() {
    if (_done) return;
    _services?.sounds.stopEffects();
    _services?.voice.stop();
    _finish();
  }

  @override
  void dispose() {
    _stillTimer?.cancel();
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: AppLocalizations.of(context).appTitle,
      image: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: _skip,
        child: AnimatedBuilder(
          animation: _clock,
          builder: (context, _) =>
              LogoStage(time: _still ? LogoStage.settled : _clock.value),
        ),
      ),
    );
  }
}

/// The goodbye when a parent closes the app: Yako waves, the logo folds back
/// into the little Earth, and the app quits.
class LogoOutro extends StatefulWidget {
  const LogoOutro({super.key, required this.onDone});

  final VoidCallback onDone;

  static const Duration length = Duration(milliseconds: 2100);

  /// Covers the screen with the goodbye, then closes the app through [lock].
  static Future<void> playAndQuit(BuildContext context, KidLock lock) async {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return lock.quit();
    }
    await Navigator.of(context, rootNavigator: true).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 250),
        pageBuilder: (_, _, _) => LogoOutro(onDone: lock.quit),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  /// The moment of the opening animation to show at [t] (0 to 1): waving
  /// first, then the opening quickly backwards.
  static double timeAt(double t) {
    const wave = 0.45;
    if (t < wave) return LogoStage.settled + 0.6 + t / wave;
    final back = Curves.easeIn.transform((t - wave) / (1 - wave));
    return LogoStage.settled * (1 - back);
  }

  @override
  State<LogoOutro> createState() => _LogoOutroState();
}

class _LogoOutroState extends State<LogoOutro>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: LogoOutro.length,
  );

  @override
  void initState() {
    super.initState();
    _clock.forward().whenComplete(() {
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AbsorbPointer(
    child: AnimatedBuilder(
      animation: _clock,
      builder: (context, _) => LogoStage(time: LogoOutro.timeAt(_clock.value)),
    ),
  );
}
