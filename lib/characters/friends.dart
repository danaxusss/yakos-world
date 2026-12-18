import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../app/app_services.dart';
import '../audio/sounds.dart';
import '../l10n/generated/app_localizations.dart';
import '../widgets/yako_motion.dart';
import 'friend_painters.dart';

export '../widgets/yako_motion.dart' show YakoMotion;

/// Yako's friends. Each one hosts an island and cheers in its games. Their
/// pictures are in `assets/characters/friends/`; the code drawings in
/// `friend_painters.dart` are the fallback when a picture is missing.
enum Friend {
  kiki(paintKiki, Color(0xFF3FAE5A)),
  jamal(paintJamal, Color(0xFFD9A35E)),
  qonfod(paintQonfod, Color(0xFF94694A)),
  bip(paintBip, Color(0xFF6B5CA5)),
  bellarej(paintBellarej, Color(0xFFE8743B)),
  mimi(paintMimi, Color(0xFFB0B4BE)),
  tala(paintTala, Color(0xFF5DBB63)),
  salma(paintSalma, Color(0xFF7A8B3C));

  const Friend(this.paint, this.color);

  final FriendPainterFn paint;

  /// The friend's main colour, for badges and backgrounds.
  final Color color;

  /// ARB key of the friend's name: `friendKiki`.
  String get nameKey => 'friend${name[0].toUpperCase()}${name.substring(1)}';

  /// ARB key of the friend's hello on their island: `friendKikiHello`.
  String get helloKey => '${nameKey}Hello';

  String displayName(AppLocalizations l10n) => switch (this) {
    Friend.kiki => l10n.friendKiki,
    Friend.jamal => l10n.friendJamal,
    Friend.qonfod => l10n.friendQonfod,
    Friend.bip => l10n.friendBip,
    Friend.bellarej => l10n.friendBellarej,
    Friend.mimi => l10n.friendMimi,
    Friend.tala => l10n.friendTala,
    Friend.salma => l10n.friendSalma,
  };

  /// Picture of this friend in [pose].
  String asset(FriendPose pose) =>
      'assets/characters/friends/${name}_${pose.name}.png';

  String hello(AppLocalizations l10n) => switch (this) {
    Friend.kiki => l10n.friendKikiHello,
    Friend.jamal => l10n.friendJamalHello,
    Friend.qonfod => l10n.friendQonfodHello,
    Friend.bip => l10n.friendBipHello,
    Friend.bellarej => l10n.friendBellarejHello,
    Friend.mimi => l10n.friendMimiHello,
    Friend.tala => l10n.friendTalaHello,
    Friend.salma => l10n.friendSalmaHello,
  };
}

/// Poses each friend has a picture for.
enum FriendPose { standing, waving, laughing, cheering }

/// Pose that matches a motion.
FriendPose poseFor(YakoMotion motion) => switch (motion) {
  YakoMotion.wave => FriendPose.waving,
  YakoMotion.celebrate => FriendPose.cheering,
  YakoMotion.giggle => FriendPose.laughing,
  _ => FriendPose.standing,
};

/// Names of Tala's colour pictures, in [talaColors] order.
const List<String> talaColorNames = [
  'green',
  'yellow',
  'orange',
  'red',
  'purple',
  'blue',
];

/// Picture of Tala in colour [index] of [talaColors].
String talaColorAsset(int index) =>
    'assets/characters/friends/tala_${talaColorNames[index]}.png';

/// Colours Tala cycles through when tapped.
const List<Color> talaColors = [
  Color(0xFF5DBB63),
  Color(0xFFE8B931),
  Color(0xFFE8743B),
  Color(0xFFD64541),
  Color(0xFF8E6BC7),
  Color(0xFF2B9BC4),
];

/// A friend, alive: blinks, breathes, waves hello and giggles when tapped.
/// Motion stops when the platform asks for reduced motion.
class FriendView extends StatefulWidget {
  const FriendView(
    this.friend, {
    super.key,
    this.height = 160,
    this.motion,
    this.onTap,
    this.random,
  });

  final Friend friend;
  final double height;

  /// Plays this motion when it changes (for example `celebrate` on a right
  /// answer). The friend waves when first shown.
  final YakoMotion? motion;
  final VoidCallback? onTap;
  final Random? random;

  @override
  State<FriendView> createState() => _FriendViewState();
}

class _FriendViewState extends State<FriendView> with TickerProviderStateMixin {
  late final AnimationController _move = AnimationController(vsync: this)
    ..addStatusListener(_onMoveStatus);
  late final AnimationController _blink = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );
  late final Random _random = widget.random ?? Random();
  YakoMotion _current = YakoMotion.wave;
  Timer? _blinkTimer;
  Timer? _restTimer;
  bool _reduceMotion = false;
  bool _started = false;
  int _hue = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      _stopAll();
    } else if (!_started) {
      _started = true;
      _play(widget.motion ?? YakoMotion.wave);
      _scheduleBlink();
    }
  }

  @override
  void didUpdateWidget(FriendView old) {
    super.didUpdateWidget(old);
    final motion = widget.motion;
    if (motion != null && motion != old.motion) _play(motion);
  }

  void _stopAll() {
    _blinkTimer?.cancel();
    _restTimer?.cancel();
    _move
      ..stop()
      ..value = 0;
    _blink
      ..stop()
      ..value = 0;
  }

  void _scheduleBlink() {
    _blinkTimer?.cancel();
    _blinkTimer = Timer(
      Duration(milliseconds: 2200 + _random.nextInt(2600)),
      () {
        if (!mounted || _reduceMotion) return;
        _blink.forward(from: 0).then((_) {
          if (mounted) _blink.reverse();
        });
        _scheduleBlink();
      },
    );
  }

  void _play(YakoMotion motion) {
    if (_reduceMotion || !mounted) return;
    _restTimer?.cancel();
    _current = motion;
    _move
      ..duration = motion.duration
      ..forward(from: 0);
  }

  void _onMoveStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    _restTimer?.cancel();
    _restTimer = Timer(
      const Duration(milliseconds: 2400),
      () => _play(YakoMotion.idle),
    );
  }

  void _tapped() {
    _play(YakoMotion.giggle);
    AppServices.maybeOf(context)?.sounds.play(Sfx.giggle);
    if (widget.friend == Friend.tala) {
      setState(() => _hue = (_hue + 1) % talaColors.length);
    }
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _restTimer?.cancel();
    _move.dispose();
    _blink.dispose();
    super.dispose();
  }

  /// Picture for the running motion; the pose shows only mid-motion so a
  /// friend settles back to standing.
  String _pictureFor(YakoMotion motion, double t) {
    final pose = t > 0 && t < 1 ? poseFor(motion) : FriendPose.standing;
    if (widget.friend == Friend.tala &&
        _hue != 0 &&
        pose == FriendPose.standing) {
      return talaColorAsset(_hue);
    }
    return widget.friend.asset(pose);
  }

  @override
  Widget build(BuildContext context) {
    final mirror = Directionality.of(context) == TextDirection.rtl ? -1.0 : 1.0;
    final size = Size.square(widget.height);
    final picture = AnimatedBuilder(
      animation: Listenable.merge([_move, _blink]),
      builder: (context, _) {
        final t = _move.value;
        final frame = yakoFrame(_current, t);
        final waving = _current == YakoMotion.wave
            ? sin(pi * t)
            : _current == YakoMotion.celebrate
            ? sin(pi * t) * 0.8
            : 0.0;
        final smiling = switch (_current) {
          YakoMotion.celebrate || YakoMotion.giggle => sin(pi * t),
          _ => 0.0,
        };
        final look = FriendLook(
          blink: _blink.value,
          smile: smiling,
          wave: waving,
          hue: widget.friend == Friend.tala ? talaColors[_hue] : null,
        );
        return Transform.translate(
          offset: Offset(0, -frame.lift * widget.height),
          child: Transform(
            alignment: Alignment.bottomCenter,
            transform: Matrix4.identity()
              ..rotateZ(frame.turn * mirror)
              ..scaleByDouble(frame.scaleX * mirror, frame.scaleY, 1, 1),
            child: SizedBox.fromSize(
              size: size,
              child: Image.asset(
                _pictureFor(_current, t),
                fit: BoxFit.contain,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) => CustomPaint(
                  size: size,
                  painter: FriendPainter(widget.friend, look),
                ),
              ),
            ),
          ),
        );
      },
    );
    final onTap = widget.onTap;
    return Semantics(
      image: true,
      label: widget.friend.displayName(AppLocalizations.of(context)),
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => _tapped(),
        child: onTap == null
            ? picture
            : GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onTap,
                child: picture,
              ),
      ),
    );
  }
}

/// Paints [friend] with [look], scaled from the 100 × 100 design box.
class FriendPainter extends CustomPainter {
  const FriendPainter(this.friend, [this.look = FriendLook.rest]);

  final Friend friend;
  final FriendLook look;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = min(size.width, size.height) / 100;
    canvas
      ..save()
      ..translate(
        (size.width - 100 * scale) / 2,
        (size.height - 100 * scale) / 2,
      )
      ..scale(scale);
    friend.paint(canvas, look);
    canvas.restore();
  }

  @override
  bool shouldRepaint(FriendPainter old) =>
      old.friend != friend ||
      old.look.blink != look.blink ||
      old.look.smile != look.smile ||
      old.look.wave != look.wave ||
      old.look.hue != look.hue;
}
