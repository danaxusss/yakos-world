import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'micro_motion.dart';
import 'motion_prefs.dart';

/// Right and wrong feedback around a choice card, the same in every game.
///
/// When [correct] turns true the card bounces, sparkles and gets a round
/// green tick. Each time [wrongs] goes up it wobbles gently, so it never
/// feels like failing (CLAUDE.md: no failure feel for ages 2–4). With
/// reduced motion only the tick shows.
class AnswerFeedback extends StatefulWidget {
  const AnswerFeedback({
    super.key,
    required this.child,
    this.correct = false,
    this.wrongs = 0,
    this.tickSize = 40,
  });

  final Widget child;
  final bool correct;

  /// Bump this to play the wobble again.
  final int wrongs;
  final double tickSize;

  static const Duration bounceTime = Duration(milliseconds: 650);
  static const Duration wobbleTime = Duration(milliseconds: 480);

  /// Scale of the card [t] (0–1) into the bounce: up to 1.18, a small dip,
  /// and resting a little bigger than before.
  static double bounceScale(double t) {
    if (t <= 0) return 1;
    if (t >= 1) return 1.06;
    if (t < 0.3) return 1 + 0.18 * Curves.easeOut.transform(t / 0.3);
    final k = (t - 0.3) / 0.7;
    return 1.06 + 0.12 * cos(k * pi * 2.5) * (1 - k);
  }

  /// Sideways shift (as a share of the width) and turn [t] into the wobble.
  static ({double dx, double turn}) wobbleAt(double t) {
    if (t <= 0 || t >= 1) return (dx: 0, turn: 0);
    final fade = 1 - t;
    final w = sin(t * pi * 4);
    return (dx: 0.04 * w * fade, turn: 0.06 * w * fade);
  }

  @override
  State<AnswerFeedback> createState() => _AnswerFeedbackState();
}

class _AnswerFeedbackState extends State<AnswerFeedback>
    with TickerProviderStateMixin {
  late final AnimationController _bounce = AnimationController(
    vsync: this,
    duration: AnswerFeedback.bounceTime,
    value: widget.correct ? 1 : 0,
  );
  late final AnimationController _wobble = AnimationController(
    vsync: this,
    duration: AnswerFeedback.wobbleTime,
  );
  int _sparkle = 0;

  @override
  void didUpdateWidget(AnswerFeedback old) {
    super.didUpdateWidget(old);
    final still = reduceMotionOf(context);
    if (widget.correct && !old.correct) {
      _sparkle++;
      if (still) {
        _bounce.value = 1;
      } else {
        _bounce.forward(from: 0);
      }
    } else if (!widget.correct && old.correct) {
      _bounce.value = 0;
    }
    if (widget.wrongs > old.wrongs && !still) _wobble.forward(from: 0);
  }

  @override
  void dispose() {
    _bounce.dispose();
    _wobble.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return AnimatedBuilder(
      animation: Listenable.merge([_bounce, _wobble]),
      child: SparkleBurst(
        trigger: _sparkle,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            widget.child,
            if (widget.correct)
              PositionedDirectional(
                top: -widget.tickSize * 0.25,
                end: -widget.tickSize * 0.25,
                child: _Tick(size: widget.tickSize),
              ),
          ],
        ),
      ),
      builder: (context, child) {
        final scale = widget.correct
            ? AnswerFeedback.bounceScale(_bounce.value)
            : 1.0;
        final w = AnswerFeedback.wobbleAt(_wobble.value);
        return LayoutBuilder(
          builder: (context, c) {
            final width = c.maxWidth.isFinite ? c.maxWidth : 120;
            return Transform.translate(
              offset: Offset(w.dx * width * (rtl ? -1 : 1), 0),
              child: Transform.rotate(
                angle: w.turn,
                child: Transform.scale(scale: scale, child: child),
              ),
            );
          },
        );
      },
    );
  }
}

/// A round green tick that pops in.
class _Tick extends StatelessWidget {
  const _Tick({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: reduceMotionOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 380),
      curve: Curves.elasticOut,
      builder: (context, t, child) => Transform.scale(scale: t, child: child),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: const Color(0xFF3E9B4F),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: const [
            BoxShadow(color: Color(0x33000000), blurRadius: 4),
          ],
        ),
        child: Icon(Icons.check_rounded, color: Colors.white, size: size * 0.7),
      ),
    );
  }
}

/// Breathes its child in and out while [active], so a toddler finds the
/// button to press next. Still when motion is reduced.
class Pulse extends StatefulWidget {
  const Pulse({super.key, required this.child, this.active = true});

  final Widget child;
  final bool active;

  static const Duration period = Duration(milliseconds: 900);
  static const int breaths = 12;

  @override
  State<Pulse> createState() => _PulseState();
}

class _PulseState extends State<Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Pulse.period,
  );
  bool _done = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(Pulse old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (widget.active && !reduceMotionOf(context)) {
      // A dozen breaths (about 11 s), then still: enough to be found, and
      // the screen settles.
      if (!_controller.isAnimating && !_done) {
        _done = true;
        _controller
            .repeat(reverse: true, count: Pulse.breaths)
            .whenCompleteOrCancel(() {
              if (mounted) _controller.value = 0;
            });
      }
    } else {
      _done = false;
      _controller
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: Tween<double>(begin: 1, end: 1.14).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
      ),
      child: widget.child,
    );
  }
}
