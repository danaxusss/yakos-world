import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../app/app_services.dart';
import '../audio/sounds.dart';
import '../l10n/generated/app_localizations.dart';
import '../widgets/motion_prefs.dart';
import '../widgets/yako_motion.dart';
import 'cast.dart';
import 'cast_scope.dart';
import 'cousins.dart';

export 'cousins.dart' show Cousin;

/// How a cousin moves. Each value is also the name of a trigger in the
/// cousins' future Rive state machine, so swapping the PNG pictures for Rive
/// does not change any screen. Until then every motion shows one of the
/// cousin's pictures, moved in code.
enum CousinMotion {
  /// Soft bobbing while nothing else happens.
  idle(
    Duration(milliseconds: 1600),
    body: 'turnaround_front',
    face: 'expression_happy',
  ),

  /// A friendly rock while waving hello.
  wave(
    Duration(milliseconds: 1000),
    body: 'pose_waving',
    face: 'expression_happy',
    sound: Sfx.giggle,
  ),

  /// A big jump: squash, stretch up, squash on landing.
  jump(
    Duration(milliseconds: 900),
    body: 'pose_jumping',
    face: 'expression_laughing',
    sound: Sfx.whoosh,
  ),

  /// Quick little bounces while clapping.
  clap(
    Duration(milliseconds: 800),
    body: 'pose_clapping',
    face: 'expression_proud',
    sound: Sfx.tap,
  ),

  /// Two happy hops with a lean: a finished game.
  cheer(
    Duration(milliseconds: 1100),
    body: 'pose_thumbs_up',
    face: 'expression_laughing',
    sound: Sfx.giggle,
  ),

  /// A slow tilt from side to side.
  think(
    Duration(milliseconds: 1800),
    body: 'turnaround_three_quarter_left',
    face: 'expression_thinking',
    held: true,
  ),

  /// Little steps, for walking across a beach.
  walk(
    Duration(milliseconds: 1200),
    body: 'pose_walking',
    face: 'expression_happy',
  ),

  /// A small droop. Gentle, never a failure.
  sad(
    Duration(milliseconds: 1200),
    body: 'turnaround_front',
    face: 'expression_sad',
    held: true,
  );

  const CousinMotion(
    this.duration, {
    required this.body,
    required this.face,
    this.sound,
    this.held = false,
  });

  /// How long one play of the motion lasts.
  final Duration duration;

  /// Whole-body picture shown while this motion plays.
  final String body;

  /// Head-and-shoulders picture shown while this motion plays.
  final String face;

  /// Sound played when a tap starts this motion.
  final Sfx? sound;

  /// Held motions ([think], [sad]) stay until the screen asks for another;
  /// the others play once and the cousin goes back to [idle].
  final bool held;

  /// The picture for [framing].
  String picture(CousinFraming framing) =>
      framing == CousinFraming.body ? body : face;

  /// Motions a tap picks from: always something happy.
  static const List<CousinMotion> tapReactions = [wave, jump, clap, cheer];
}

/// Which pictures a [CousinView] uses.
enum CousinFraming {
  /// Whole body: poses and the front turnaround.
  body,

  /// Head and shoulders: the expressions.
  face,
}

/// Where a cousin is at one moment of [motion]: same units as [YakoFrame]
/// (fractions of the cousin's height, radians). Every motion starts and ends
/// at rest so motions follow each other without a jump.
YakoFrame cousinFrame(CousinMotion motion, double t) {
  final p = t.clamp(0.0, 1.0);
  final s = sin(pi * p);
  switch (motion) {
    case CousinMotion.idle:
      return YakoFrame(
        lift: 0.015 * s,
        scaleY: 1 + 0.02 * s,
        scaleX: 1 - 0.01 * s,
      );
    case CousinMotion.wave:
      return YakoFrame(turn: 0.07 * sin(4 * pi * p) * (1 - p), lift: 0.02 * s);
    case CousinMotion.jump:
      // Crouch (0–0.18), fly (0.18–0.82), land with a squash (0.82–1).
      const up = 0.18, down = 0.82;
      if (p < up) {
        final k = sin(pi * p / up) * 0.12;
        return YakoFrame(scaleY: 1 - k, scaleX: 1 + k * 0.7);
      }
      if (p > down) {
        final k = sin(pi * (p - down) / (1 - down)) * 0.1;
        return YakoFrame(scaleY: 1 - k, scaleX: 1 + k * 0.7);
      }
      final f = sin(pi * (p - up) / (down - up));
      // Stretched on the way up and down, round at the top.
      final stretch = 0.08 * sin(2 * pi * (p - up) / (down - up)).abs();
      return YakoFrame(
        lift: 0.22 * f,
        scaleY: 1 + stretch,
        scaleX: 1 - stretch * 0.6,
      );
    case CousinMotion.clap:
      final beat = sin(4 * pi * p).abs();
      return YakoFrame(
        lift: 0.025 * beat * s,
        scaleY: 1 - 0.04 * beat * s,
        scaleX: 1 + 0.03 * beat * s,
      );
    case CousinMotion.cheer:
      final hop = sin(2 * pi * p).abs();
      final squash = pow(1 - hop, 6) * s * 0.12;
      return YakoFrame(
        lift: 0.15 * hop,
        scaleY: 1 - squash + 0.04 * hop,
        scaleX: 1 + squash - 0.02 * hop,
        turn: 0.06 * sin(2 * pi * p),
      );
    case CousinMotion.think:
      return YakoFrame(turn: 0.06 * sin(2 * pi * p), scaleY: 1 + 0.01 * s);
    case CousinMotion.walk:
      final step = sin(4 * pi * p).abs();
      return YakoFrame(
        lift: 0.03 * step,
        scaleY: 1 + 0.02 * step,
        turn: 0.03 * sin(4 * pi * p),
      );
    case CousinMotion.sad:
      return YakoFrame(
        scaleY: 1 - 0.06 * s,
        scaleX: 1 + 0.03 * s,
        turn: -0.03 * s,
      );
  }
}

/// Fires cousin motions from outside, like Rive triggers: the same motion
/// can be fired twice in a row.
class CousinController extends ChangeNotifier {
  CousinMotion? _last;

  /// The motion fired last, or null.
  CousinMotion? get last => _last;

  void fire(CousinMotion motion) {
    _last = motion;
    notifyListeners();
  }
}

/// The cousin's name, as shown to screen readers.
String cousinName(Cousin cousin, AppLocalizations l10n) => switch (cousin) {
  Cousin.fati => l10n.animCousinFati,
  Cousin.jasmine => l10n.animCousinJasmine,
  Cousin.jawhar => l10n.animCousinJawhar,
  Cousin.lyna => l10n.animCousinLyna,
};

/// One of Yako's cousins, alive: shows the picture of each motion and moves
/// it in code (squash, stretch, bounce, tilt). Tapping makes them react with
/// a happy pose and a sound. Pictures still swap when motion is reduced, so
/// every tap is answered.
class CousinView extends StatefulWidget {
  const CousinView(
    this.cousin, {
    super.key,
    this.height = 160,
    this.motion,
    this.controller,
    this.framing = CousinFraming.body,
    this.onTap,
    this.reactToTaps = true,
    this.ambient = true,
    this.random,
  });

  final Cousin cousin;
  final double height;

  /// Plays this motion when it changes. [CousinMotion.think] and
  /// [CousinMotion.sad] are held while set. Null starts with a wave.
  final CousinMotion? motion;

  /// Fires motions without rebuilding, for example from a game.
  final CousinController? controller;
  final CousinFraming framing;
  final VoidCallback? onTap;

  /// When true (the default) a tap plays a happy motion and a sound.
  final bool reactToTaps;

  /// When false the cousin does not bob by itself between motions.
  final bool ambient;
  final Random? random;

  /// Width over height of the cousin's box; every picture fits inside it.
  static const double aspectRatio = 0.62;

  /// Pause after a motion before the cousin goes back to rest.
  static const Duration restPause = Duration(milliseconds: 1400);

  @override
  State<CousinView> createState() => _CousinViewState();
}

class _CousinViewState extends State<CousinView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this)
    ..addStatusListener(_onStatus);
  late final Random _random = widget.random ?? Random();
  CousinMotion _current = CousinMotion.idle;
  CousinMotion _shown = CousinMotion.idle;
  Timer? _restTimer;
  bool _reduceMotion = false;
  bool _started = false;
  int _lastTap = -1;

  CousinMotion get _rest {
    final m = widget.motion;
    return m != null && m.held ? m : CousinMotion.idle;
  }

  @override
  void initState() {
    super.initState();
    widget.controller?.addListener(_fired);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = reduceMotionOf(context);
    if (!_started) {
      _started = true;
      _play(widget.motion ?? CousinMotion.wave);
    } else if (_reduceMotion) {
      _controller
        ..stop()
        ..value = 0;
    }
  }

  @override
  void didUpdateWidget(CousinView old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller?.removeListener(_fired);
      widget.controller?.addListener(_fired);
    }
    final motion = widget.motion;
    if (motion != null && motion != old.motion) _play(motion);
  }

  void _fired() {
    final m = widget.controller?.last;
    if (m != null) _play(m);
  }

  void _play(CousinMotion motion) {
    if (!mounted) return;
    _restTimer?.cancel();
    if (_shown != motion) setState(() => _shown = motion);
    _current = motion;
    if (_reduceMotion) {
      // Still answer: the picture changes, then goes back to rest.
      _scheduleRest();
      return;
    }
    _controller
      ..duration = motion.duration
      ..forward(from: 0);
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) _scheduleRest();
  }

  void _scheduleRest() {
    _restTimer?.cancel();
    final rest = _rest;
    if (_current == rest && !widget.ambient) return;
    _restTimer = Timer(CousinView.restPause, () {
      if (!mounted) return;
      if (_current == rest) {
        // Already resting: keep bobbing (or thinking) now and then.
        if (widget.ambient && !_reduceMotion) _play(rest);
      } else {
        _play(rest);
      }
    });
  }

  void _tapped() {
    if (!widget.reactToTaps) return;
    // Never the same reaction twice in a row.
    var i = _random.nextInt(CousinMotion.tapReactions.length);
    if (i == _lastTap) i = (i + 1) % CousinMotion.tapReactions.length;
    _lastTap = i;
    final motion = CousinMotion.tapReactions[i];
    _play(motion);
    final sound = motion.sound;
    if (sound != null) AppServices.maybeOf(context)?.sounds.play(sound);
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_fired);
    _restTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  /// The height of whoever is seen in this cousin's place.
  double _size(BuildContext context) =>
      CastScope.of(context)
          .playing(GameCharacter.values.byName(widget.cousin.name))
          .cousin
          ?.size ??
      1;

  @override
  Widget build(BuildContext context) {
    final mirror = Directionality.of(context) == TextDirection.rtl ? -1.0 : 1.0;
    final image = SizedBox(
      height: widget.height,
      width: widget.height * CousinView.aspectRatio,
      // A baby stands lower than the others; the box to tap stays as big.
      child: FractionallySizedBox(
        heightFactor: widget.framing == CousinFraming.body ? _size(context) : 1,
        alignment: Alignment.bottomCenter,
        child: Image.asset(
          widget.cousin.asset(_shown.picture(widget.framing)),
          fit: BoxFit.contain,
          alignment: Alignment.bottomCenter,
          gaplessPlayback: true,
          filterQuality: FilterQuality.medium,
          excludeFromSemantics: true,
          errorBuilder: (_, _, _) => const SizedBox.shrink(),
        ),
      ),
    );
    final animated = AnimatedBuilder(
      animation: _controller,
      child: image,
      builder: (context, child) {
        final frame = cousinFrame(_current, _controller.value);
        return Transform.translate(
          offset: Offset(0, -frame.lift * widget.height),
          child: Transform(
            alignment: Alignment.bottomCenter,
            transform: Matrix4.identity()
              ..rotateZ(frame.turn * mirror)
              ..scaleByDouble(frame.scaleX, frame.scaleY, 1, 1),
            child: child,
          ),
        );
      },
    );
    final onTap = widget.onTap;
    return Semantics(
      image: true,
      label: cousinName(widget.cousin, AppLocalizations.of(context)),
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => _tapped(),
        child: onTap == null
            ? animated
            : GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onTap,
                child: animated,
              ),
      ),
    );
  }
}
