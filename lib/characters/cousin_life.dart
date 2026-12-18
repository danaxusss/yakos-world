import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../widgets/motion_prefs.dart';
import '../world/map_life.dart';
import 'cousin_view.dart';

/// Cousins living in the world: they wander along a beach and peek in beside
/// Yako. Ambient moves only happen while [MapLife.ambient] is on (tests turn
/// it off so `pumpAndSettle` settles) and the platform allows motion; taps
/// always get a reaction and a sound from [CousinView].

/// True when cousins may move about by themselves.
bool cousinsMayRoam(BuildContext context) =>
    MapLife.ambient && !reduceMotionOf(context);

/// A cousin strolling to and fro on an island's beach. Sits inside a
/// positioned slot and walks up to [range] logical pixels toward the end of
/// the reading direction, now and then waving on arrival.
class WanderingCousin extends StatefulWidget {
  const WanderingCousin(
    this.cousin, {
    super.key,
    this.height = 80,
    this.range = 40,
    this.random,
  });

  final Cousin cousin;
  final double height;
  final double range;
  final Random? random;

  /// Width of the slot to give this widget.
  double get width => height * CousinView.aspectRatio + range;

  @override
  State<WanderingCousin> createState() => _WanderingCousinState();
}

class _WanderingCousinState extends State<WanderingCousin>
    with SingleTickerProviderStateMixin {
  late final Random _random = widget.random ?? Random();
  late final AnimationController _walk = AnimationController(
    vsync: this,
    duration: CousinMotion.walk.duration,
  )..addStatusListener(_arrived);
  final CousinController _cousin = CousinController();
  Timer? _next;
  double _from = 0;
  double _to = 0;
  bool _backwards = false;
  bool _roam = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final roam = cousinsMayRoam(context);
    if (roam == _roam) return;
    _roam = roam;
    if (roam) {
      _schedule();
    } else {
      _next?.cancel();
      _walk.stop();
    }
  }

  void _schedule() {
    _next?.cancel();
    _next = Timer(
      Duration(milliseconds: 3500 + _random.nextInt(5000)),
      _stroll,
    );
  }

  void _stroll() {
    if (!mounted || !_roam) return;
    _from = _position;
    // Somewhere else on the beach, not just a shuffle.
    var to = _random.nextDouble() * widget.range;
    if ((to - _from).abs() < widget.range * 0.35) to = widget.range - _from;
    _to = to;
    setState(() => _backwards = _to < _from);
    _cousin.fire(CousinMotion.walk);
    _walk.forward(from: 0);
  }

  void _arrived(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    if (_random.nextInt(3) == 0) _cousin.fire(CousinMotion.wave);
    if (_roam) _schedule();
  }

  double get _position =>
      _from + (_to - _from) * Curves.easeInOut.transform(_walk.value);

  @override
  void dispose() {
    _next?.cancel();
    _walk.dispose();
    _cousin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final view = CousinView(
      widget.cousin,
      height: widget.height,
      controller: _cousin,
      motion: CousinMotion.idle,
      ambient: _roam,
      random: widget.random,
    );
    return SizedBox(
      width: widget.width,
      height: widget.height * 1.25,
      child: AnimatedBuilder(
        animation: _walk,
        child: Transform.flip(flipX: _backwards != rtl, child: view),
        builder: (context, child) => Align(
          alignment: AlignmentDirectional.bottomStart,
          child: Transform.translate(
            offset: Offset(_position * (rtl ? -1 : 1), 0),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// The cousins taking turns to peek in from below: one pops up, waves, stays
/// a while and ducks down again, then the next one comes. When ambient
/// motion is off the first cousin just stands there. Tapping a cousin makes
/// them react and stay a little longer.
class PeekingCousins extends StatefulWidget {
  const PeekingCousins({
    super.key,
    this.cousins = Cousin.values,
    this.height = 130,
    this.random,
  });

  final List<Cousin> cousins;
  final double height;
  final Random? random;

  /// How long a cousin stays up between peeks.
  static const Duration stay = Duration(seconds: 6);

  /// How long nobody is there.
  static const Duration away = Duration(seconds: 3);

  @override
  State<PeekingCousins> createState() => _PeekingCousinsState();
}

class _PeekingCousinsState extends State<PeekingCousins>
    with SingleTickerProviderStateMixin {
  late final AnimationController _rise = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
    reverseDuration: const Duration(milliseconds: 350),
    value: 1,
  );
  Timer? _timer;
  int _index = 0;
  bool _roam = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final roam = cousinsMayRoam(context);
    if (roam == _roam) return;
    _roam = roam;
    if (roam) {
      _stayUp();
    } else {
      _timer?.cancel();
      _rise.value = 1;
    }
  }

  void _stayUp([Duration time = PeekingCousins.stay]) {
    _timer?.cancel();
    _timer = Timer(time, _duck);
  }

  Future<void> _duck() async {
    if (!mounted || !_roam) return;
    await _rise.reverse();
    if (!mounted || !_roam) return;
    _timer = Timer(PeekingCousins.away, () {
      if (!mounted || !_roam) return;
      setState(() => _index = (_index + 1) % widget.cousins.length);
      _rise.forward();
      _stayUp();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _rise.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cousin = widget.cousins[_index % widget.cousins.length];
    final height = widget.height;
    return SizedBox(
      width: height * CousinView.aspectRatio,
      height: height * 1.3,
      child: ClipRect(
        child: AnimatedBuilder(
          animation: _rise,
          builder: (context, child) {
            final t = Curves.easeOutBack.transform(_rise.value);
            return FractionalTranslation(
              translation: Offset(0, 1 - t),
              child: child,
            );
          },
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Listener(
              // A tapped cousin stays up a little longer.
              onPointerDown: (_) {
                if (_roam && _rise.value > 0) _stayUp();
              },
              child: CousinView(
                cousin,
                key: ValueKey(cousin),
                height: height,
                ambient: _roam,
                random: widget.random,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
