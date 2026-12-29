import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../audio/sounds.dart';
import '../../audio/voice.dart';
import '../../characters/friends.dart';
import '../../content/numerals.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../rewards/celebration.dart';
import '../../widgets/friend_game_bar.dart';
import 'balance.dart';
import '../../widgets/game_frame.dart';

/// "Balance the scale" on Number Beach: a basket with a number sits on one
/// pan; the child puts numbered weights on the other pan until the beam is
/// level. Idea from GCompris "Balance the scales", written from scratch.
class BalanceScreen extends StatefulWidget {
  const BalanceScreen({super.key, this.random, this.rounds = 5});

  final Random? random;
  final int rounds;

  @override
  State<BalanceScreen> createState() => _BalanceScreenState();
}

class _BalanceScreenState extends State<BalanceScreen> {
  BalanceSession? _session;
  String _sessionId = '';
  FriendReaction _reaction = FriendReaction.hello;
  bool _celebrating = false;
  Timer? _next;

  AppServices get _services => AppServices.of(context);
  String get _lang => Localizations.localeOf(context).languageCode;
  int? get _profileId => _services.settings.activeProfile?.id;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_session == null) _start();
  }

  @override
  void dispose() {
    _next?.cancel();
    super.dispose();
  }

  void _start() {
    _sessionId = DateTime.now().microsecondsSinceEpoch.toString();
    _session = BalanceSession(
      band: _services.settings.ageBand,
      totalRounds: widget.rounds,
      random: widget.random,
    );
    _celebrating = false;
    _reaction = _reaction.next(YakoMotion.wave);
    // Speak once the first frame is up, so the locale is ready.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _ask();
    });
  }

  void _say(String text, List<String> clips) =>
      _services.voice.say(Utterance(text, clips: clips), language: _lang);

  String _ui(String key) => 'assets/audio/$_lang/ui/$key.mp3';
  String _number(int n) => 'assets/audio/$_lang/numbers/$n.mp3';

  void _ask() {
    final session = _session;
    if (session == null || _celebrating) return;
    final l10n = AppLocalizations.of(context);
    _say(l10n.balanceInstruction(session.target), [
      _ui('balanceInstruction'),
      _number(session.target),
    ]);
  }

  void _react(YakoMotion motion) => _reaction = _reaction.next(motion);

  void _place(int index) {
    final session = _session!;
    final l10n = AppLocalizations.of(context);
    switch (session.place(index)) {
      case BalanceOutcome.placed:
        _services.sounds.play(Sfx.tap);
        _say('${session.panTotal}', [_number(session.panTotal)]);
        setState(() => _react(YakoMotion.giggle));
      case BalanceOutcome.tooHeavy:
        _services.sounds.play(Sfx.tryAgain);
        _say(l10n.balanceTooHeavy, [_ui('balanceTooHeavy')]);
        setState(() => _react(YakoMotion.think));
      case BalanceOutcome.balanced:
        _balanced();
      default:
        break;
    }
  }

  void _takeBack(int index) {
    final session = _session!;
    switch (session.takeBack(index)) {
      case BalanceOutcome.removed:
        _services.sounds.play(Sfx.whoosh);
        if (session.panTotal > 0) {
          _say('${session.panTotal}', [_number(session.panTotal)]);
        }
        setState(() => _react(YakoMotion.encourage));
      case BalanceOutcome.balanced:
        _balanced();
      default:
        break;
    }
  }

  void _balanced() {
    final session = _session!;
    final l10n = AppLocalizations.of(context);
    _services.sounds.play(Sfx.correct);
    unawaited(
      _services.db.recordAttempt(
        profileId: _profileId,
        skillId: 'math.balance.${session.target}',
        sessionId: _sessionId,
        correct: session.firstTry,
      ),
    );
    final weights = session.panWeights;
    if (weights.length == 2) {
      final [a, b] = weights;
      _say(l10n.sumAnswer(a, b, session.target), [
        'assets/audio/$_lang/adding/${a}_plus_$b.mp3',
      ]);
    } else {
      _say(l10n.balanceThatMakes(session.target), [
        _ui('balanceThatMakes'),
        _number(session.target),
      ]);
    }
    setState(() => _react(YakoMotion.celebrate));
    _next = Timer(const Duration(milliseconds: 2600), _advance);
  }

  void _advance() {
    if (!mounted) return;
    final session = _session!;
    if (session.isFinished) {
      final l10n = AppLocalizations.of(context);
      _say(l10n.celebration, [_ui('celebration')]);
      unawaited(celebrateFinish(context));
      setState(() {
        _celebrating = true;
        _react(YakoMotion.celebrate);
      });
      return;
    }
    session.next();
    setState(() => _react(YakoMotion.idle));
    _ask();
  }

  /// Below this height (a phone on its side) the shelf moves beside the
  /// scale, so the weights stay big enough to tap.
  static const double shortScreen = 520;

  @override
  Widget build(BuildContext context) {
    final session = _session!;
    final short = MediaQuery.sizeOf(context).height < shortScreen;
    final scale = BalanceScale(
      key: ValueKey('balanceScale${session.roundIndex}'),
      target: session.target,
      shelf: session.shelf,
      onPan: session.onPan,
      tilt: session.tilt,
      level: session.isSolved,
      onTapBasket: _ask,
      onTapWeight: _takeBack,
    );
    final shelf = _Shelf(
      key: ValueKey('balanceShelf${session.roundIndex}'),
      weights: session.shelf,
      isOnPan: session.isOnPan,
      onTap: _place,
      margin: short ? 8 : 24,
    );
    final stars = RoundStars(
      total: session.totalRounds,
      earned: session.finishedRounds,
    );
    final List<Widget> play;
    if (_celebrating) {
      play = [
        Expanded(child: PlayAgainButton(onPressed: () => setState(_start))),
      ];
    } else if (short) {
      play = [
        Expanded(
          child: Row(
            children: [
              Expanded(flex: 3, child: scale),
              Expanded(flex: 2, child: shelf),
            ],
          ),
        ),
      ];
    } else {
      play = [Expanded(flex: 3, child: scale), Expanded(flex: 2, child: shelf)];
    }
    return Scaffold(
      backgroundColor: const Color(0xFFF6E7C8),
      body: SafeArea(
        child: GameFrame.friend(
          friendBar: FriendGameBar(
            friend: Friend.jamal,
            reaction: _reaction,
            friendHeight: short ? 88 : 130,
            onRepeat: _celebrating ? null : _ask,
          ),
          children: [
            ...play,
            Padding(
              padding: EdgeInsets.only(top: short ? 4 : 0),
              child: stars,
            ),
          ],
        ),
      ),
    );
  }
}

/// Colours of the weight blocks, one per weight.
const List<Color> weightColors = [
  Color(0xFF2B7A9B),
  Color(0xFFC8553D),
  Color(0xFF7A8B3C),
  Color(0xFF8E5BA8),
  Color(0xFFD9822B),
];

Color weightColor(int weight) =>
    weightColors[(weight - 1) % weightColors.length];

/// Largest beam angle in radians.
const double maxBeamAngle = 0.2;

/// Where the parts of the scale are for a box of [size] and a beam turned
/// by [angle] (radians, clockwise on screen: positive puts the right end
/// down). Shared by the painter and the tappable weights on the pan.
class ScaleGeometry {
  ScaleGeometry(this.size, this.angle);

  final Size size;
  final double angle;

  Offset get pivot => Offset(size.width / 2, size.height * 0.16);
  double get halfBeam => size.width * 0.3;
  double get hang => size.height * 0.5;
  double get panWidth => min(size.width * 0.38, 300);

  Offset get leftEnd =>
      pivot + Offset(-halfBeam * cos(angle), -halfBeam * sin(angle));
  Offset get rightEnd =>
      pivot + Offset(halfBeam * cos(angle), halfBeam * sin(angle));

  /// Middle of the top of each pan, where things rest.
  Offset get leftPan => leftEnd + Offset(0, hang);
  Offset get rightPan => rightEnd + Offset(0, hang);

  /// Side of a weight block on a pan: at least 72 px whenever there is room.
  int get columns => panWidth >= 3 * 76 ? 3 : 2;
  double get blockSize => min(84, panWidth / columns);

  /// Slot of the [index]th weight on the pan whose top middle is [pan]:
  /// rows filled from the bottom up.
  Rect blockSlot(Offset pan, int index) {
    final s = blockSize;
    final row = index ~/ columns;
    final column = index % columns;
    final left = pan.dx - columns * s / 2 + column * s;
    return Rect.fromLTWH(left, pan.dy - (row + 1) * s, s, s);
  }
}

/// The balance scale: a basket of [target] on the start-side pan, the
/// weights [onPan] (shelf indices into [shelf]) on the other pan. The beam
/// turns smoothly to [tilt] (positive: the weights' side is heavier).
class BalanceScale extends StatelessWidget {
  const BalanceScale({
    super.key,
    required this.target,
    required this.shelf,
    required this.onPan,
    required this.tilt,
    required this.level,
    required this.onTapBasket,
    required this.onTapWeight,
  });

  final int target;
  final List<int> shelf;
  final List<int> onPan;
  final double tilt;
  final bool level;
  final VoidCallback onTapBasket;
  final ValueChanged<int> onTapWeight;

  @override
  Widget build(BuildContext context) {
    // The basket sits on the start side, so it mirrors in RTL; the beam
    // always dips toward the heavier pan's real side.
    final basketOnLeft = Directionality.of(context) == TextDirection.ltr;
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: tilt),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutBack,
        builder: (context, t, _) => LayoutBuilder(
          builder: (context, c) {
            final angle = t * maxBeamAngle * (basketOnLeft ? 1 : -1);
            final g = ScaleGeometry(c.biggest, angle);
            final basketPan = basketOnLeft ? g.leftPan : g.rightPan;
            final weightPan = basketOnLeft ? g.rightPan : g.leftPan;
            final basketWidth = g.panWidth * 0.7;
            final basketHeight = min(basketWidth * 0.75, g.hang * 0.8);
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: CustomPaint(painter: _ScalePainter(g, level: level)),
                ),
                Positioned(
                  left: basketPan.dx - basketWidth / 2,
                  top: basketPan.dy - basketHeight,
                  width: basketWidth,
                  height: basketHeight,
                  child: _Basket(number: target, onTap: onTapBasket),
                ),
                for (final (slot, index) in onPan.indexed)
                  Positioned.fromRect(
                    key: ValueKey('pan$index'),
                    rect: g.blockSlot(weightPan, slot),
                    child: Semantics(
                      button: true,
                      label: l10n.balanceWeight(shelf[index]),
                      excludeSemantics: true,
                      child: GestureDetector(
                        onTap: () => onTapWeight(index),
                        child: Padding(
                          padding: const EdgeInsets.all(2),
                          child: WeightBlock(weight: shelf[index]),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ScalePainter extends CustomPainter {
  const _ScalePainter(this.g, {required this.level});

  final ScaleGeometry g;
  final bool level;

  @override
  void paint(Canvas canvas, Size size) {
    const wood = Color(0xFF8A5A33);
    const metal = Color(0xFF6B6B6B);
    final h = size.height;
    final pivot = g.pivot;
    // Stand: a post and a foot.
    canvas.drawLine(
      pivot,
      Offset(pivot.dx, h * 0.97),
      Paint()
        ..color = wood
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(pivot.dx, h * 0.97),
          width: g.panWidth * 0.8,
          height: 16,
        ),
        const Radius.circular(8),
      ),
      Paint()..color = wood,
    );
    // Needle: green and straight up when the scale is level.
    final needle = Offset(sin(g.angle), -cos(g.angle)) * (h * 0.12);
    canvas.drawLine(
      pivot,
      pivot + needle,
      Paint()
        ..color = level ? const Color(0xFF3C9A3C) : const Color(0xFFC8553D)
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );
    // Strings and pans.
    final string = Paint()
      ..color = metal
      ..strokeWidth = 3;
    final dish = Paint()..color = const Color(0xFFB8B8B8);
    for (final (end, pan) in [
      (g.leftEnd, g.leftPan),
      (g.rightEnd, g.rightPan),
    ]) {
      final half = g.panWidth / 2;
      canvas.drawLine(end, pan + Offset(-half, 0), string);
      canvas.drawLine(end, pan + Offset(half, 0), string);
      final path = Path()
        ..moveTo(pan.dx - half, pan.dy)
        ..lineTo(pan.dx + half, pan.dy)
        ..quadraticBezierTo(
          pan.dx + half * 0.8,
          pan.dy + 22,
          pan.dx,
          pan.dy + 22,
        )
        ..quadraticBezierTo(
          pan.dx - half * 0.8,
          pan.dy + 22,
          pan.dx - half,
          pan.dy,
        )
        ..close();
      canvas.drawPath(path, dish);
      canvas.drawCircle(end, 7, Paint()..color = metal);
    }
    // Beam and pivot.
    canvas.drawLine(
      g.leftEnd,
      g.rightEnd,
      Paint()
        ..color = wood
        ..strokeWidth = 16
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(pivot, 12, Paint()..color = const Color(0xFFD9A441));
  }

  @override
  bool shouldRepaint(_ScalePainter old) =>
      old.g.angle != g.angle || old.g.size != g.size || old.level != level;
}

/// The basket on the fixed pan, with its weight written on it. Tapping it
/// says the instruction again.
class _Basket extends StatelessWidget {
  const _Basket({required this.number, required this.onTap});

  final int number;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      decoration: BoxDecoration(
        color: const Color(0xFFB07A4A),
        border: Border.all(color: const Color(0xFF7A4F2A), width: 4),
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(8),
          bottom: Radius.circular(28),
        ),
      ),
      alignment: Alignment.center,
      child: FittedBox(
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Text(
            formatNumber(number),
            style: const TextStyle(
              fontFamily: 'Andika',
              fontSize: 56,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ),
    ),
  );
}

/// A weight block with its number.
class WeightBlock extends StatelessWidget {
  const WeightBlock({super.key, required this.weight});

  final int weight;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: weightColor(weight),
      borderRadius: BorderRadius.circular(14),
      boxShadow: const [
        BoxShadow(
          color: Color(0x33000000),
          offset: Offset(0, 3),
          blurRadius: 3,
        ),
      ],
    ),
    child: Center(
      child: FittedBox(
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Text(
            formatNumber(weight),
            style: const TextStyle(
              fontFamily: 'Andika',
              fontSize: 44,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ),
    ),
  );
}

/// The shelf of weights. A weight on the pan leaves an empty outline, so
/// the others never move.
class _Shelf extends StatelessWidget {
  const _Shelf({
    super.key,
    required this.weights,
    required this.isOnPan,
    required this.onTap,
    this.margin = 24,
  });

  final List<int> weights;
  final bool Function(int index) isOnPan;
  final ValueChanged<int> onTap;
  final double margin;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      margin: EdgeInsets.symmetric(horizontal: margin),
      decoration: BoxDecoration(
        color: const Color(0xFFE4CB98),
        borderRadius: BorderRadius.circular(32),
      ),
      child: Center(
        child: SingleChildScrollView(
          child: Wrap(
            alignment: WrapAlignment.center,
            children: [
              for (final (i, w) in weights.indexed)
                Padding(
                  padding: const EdgeInsets.all(6),
                  // Above the 72 px touch target.
                  child: SizedBox(
                    width: 84,
                    height: 84,
                    child: isOnPan(i)
                        ? DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: const Color(0x55000000),
                                width: 2,
                              ),
                            ),
                          )
                        : Semantics(
                            button: true,
                            label: l10n.balanceWeight(w),
                            excludeSemantics: true,
                            child: InkResponse(
                              key: ValueKey('shelf$i'),
                              onTap: () => onTap(i),
                              radius: 50,
                              child: WeightBlock(weight: w),
                            ),
                          ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
