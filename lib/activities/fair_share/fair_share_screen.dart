import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../audio/sounds.dart';
import '../../audio/voice.dart';
import '../../characters/cousins.dart';
import '../../characters/friends.dart';
import '../../content/numerals.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../rewards/celebration.dart';
import '../../widgets/friend_game_bar.dart';
import '../../widgets/prop_picture.dart';
import '../feed_camel/feed_camel_screen.dart' show DateFruit;
import 'fair_share.dart';
import '../../widgets/grow_to_fit.dart';
import '../../widgets/game_frame.dart';

/// "Fair share" on Number Beach: share the dates on the tray between the
/// cousins' plates so that everyone has the same (idea from GCompris "Share
/// pieces of candy", written from scratch).
class FairShareScreen extends StatefulWidget {
  const FairShareScreen({super.key, this.random, this.rounds = 5});

  final Random? random;
  final int rounds;

  @override
  State<FairShareScreen> createState() => _FairShareScreenState();
}

class _FairShareScreenState extends State<FairShareScreen> {
  FairShareSession? _session;
  String _sessionId = '';
  FriendReaction _reaction = FriendReaction.hello;
  bool _celebrating = false;
  int _wobble = 0;
  Set<int> _wobbling = const {};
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
    _session = FairShareSession(
      band: _services.settings.ageBand,
      totalRounds: widget.rounds,
      random: widget.random,
    );
    _celebrating = false;
    _wobbling = const {};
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
    if (_session == null || _celebrating) return;
    final l10n = AppLocalizations.of(context);
    _say(l10n.fairShareInstruction, [_ui('fairShareInstruction')]);
  }

  void _react(YakoMotion motion) => _reaction = _reaction.next(motion);

  void _give(int plate) {
    final session = _session!;
    switch (session.give(plate)) {
      case ShareOutcome.added:
        _services.sounds.play(Sfx.tap);
        final n = session.plates[plate];
        _say('$n', [_number(n)]);
        setState(() {
          _wobbling = const {};
          _react(YakoMotion.giggle);
        });
      case ShareOutcome.fair:
        _fair();
      case ShareOutcome.notFair:
        _notFair();
      default:
        // The round is solved: the tap still gets a sound.
        _services.sounds.play(Sfx.tap);
    }
  }

  void _takeBack(int plate) {
    final session = _session!;
    if (session.takeBack(plate) != ShareOutcome.removed) {
      _services.sounds.play(Sfx.tap);
      return;
    }
    _services.sounds.play(Sfx.whoosh);
    final n = session.plates[plate];
    _say('$n', [_number(n)]);
    setState(() => _wobbling = const {});
  }

  /// A tap on the tray: dates go out by tapping a plate, so the plates hop
  /// and the instruction is said again.
  void _tapTray() {
    _services.sounds.play(Sfx.tap);
    _ask();
    setState(() {
      _wobbling = {for (var i = 0; i < _session!.plateCount; i++) i};
      _wobble++;
      _react(YakoMotion.encourage);
    });
  }

  void _notFair() {
    final session = _session!;
    final l10n = AppLocalizations.of(context);
    _services.sounds.play(Sfx.tryAgain);
    _say(l10n.fairShareIsItFair, [_ui('fairShareIsItFair')]);
    setState(() {
      _wobbling = session.unequalPlates;
      _wobble++;
      _react(YakoMotion.think);
    });
  }

  void _fair() {
    final session = _session!;
    final l10n = AppLocalizations.of(context);
    _services.sounds.play(Sfx.correct);
    unawaited(
      _services.db.recordAttempt(
        profileId: _profileId,
        skillId: 'math.share.${session.total}.${session.plateCount}',
        sessionId: _sessionId,
        correct: session.firstTry,
      ),
    );
    _say('${l10n.fairShareEveryoneHas(session.share)} ${l10n.fairShareFair}', [
      _ui('fairShareEveryoneHas'),
      _number(session.share),
      _ui('fairShareFair'),
    ]);
    setState(() {
      _wobbling = const {};
      _react(YakoMotion.celebrate);
    });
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
    setState(() {
      _wobbling = const {};
      _react(YakoMotion.idle);
    });
    _ask();
  }

  /// Below this height (a phone on its side) the tray moves beside the
  /// plates, so dates stay big enough to tap.
  static const double shortScreen = 520;

  @override
  Widget build(BuildContext context) {
    final session = _session!;
    final short = MediaQuery.sizeOf(context).height < shortScreen;
    final plates = Row(
      children: [
        for (var i = 0; i < session.plateCount; i++)
          Expanded(
            child: _Plate(
              key: ValueKey('plate${session.roundIndex}.$i'),
              index: i,
              cousin: Cousin.values[i % Cousin.values.length],
              count: session.plates[i],
              capacity: session.total,
              wobble: _wobbling.contains(i) ? _wobble : 0,
              happy: session.isSolved,
              onTap: () => _give(i),
              onTapDate: () => _takeBack(i),
            ),
          ),
      ],
    );
    final tray = _Tray(
      key: ValueKey('tray${session.roundIndex}'),
      count: session.onTray,
      onTap: _tapTray,
      margin: short ? 8 : 24,
      dateSize: short ? 56 : 64,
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
              Expanded(flex: 3, child: plates),
              Expanded(flex: 2, child: tray),
            ],
          ),
        ),
      ];
    } else {
      play = [Expanded(flex: 3, child: plates), Expanded(flex: 2, child: tray)];
    }
    return Scaffold(
      backgroundColor: const Color(0xFFF6E7C8),
      body: SafeArea(
        child: GameFrame.friend(
          friendBar: FriendGameBar(
            friend: Friend.jamal,
            reaction: _reaction,
            friendHeight: short ? 72 : 130,
            onRepeat: _celebrating ? null : _ask,
          ),
          children: [
            ...play,
            Padding(
              padding: EdgeInsets.only(top: short ? 4 : 8),
              child: RoundStars(
                total: session.totalRounds,
                earned: session.finishedRounds,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The biggest square side for [capacity] dates laid out in a grid inside
/// [box], so a plate never overflows even if every date lands on it.
double plateDateSize(Size box, int capacity) {
  if (capacity <= 0 || box.isEmpty) return 0;
  var best = 0.0;
  for (var columns = 1; columns <= capacity; columns++) {
    final rows = (capacity + columns - 1) ~/ columns;
    final side = min(box.width / columns, box.height / rows);
    if (side > best) best = side;
  }
  return best;
}

/// A cousin's avatar above a plate. Tapping the plate gives the cousin one
/// date; tapping a date on it puts that date back on the tray.
class _Plate extends StatefulWidget {
  const _Plate({
    super.key,
    required this.index,
    required this.cousin,
    required this.count,
    required this.capacity,
    required this.wobble,
    required this.happy,
    required this.onTap,
    required this.onTapDate,
  });

  final int index;
  final Cousin cousin;
  final int count;
  final int capacity;
  final int wobble;
  final bool happy;
  final VoidCallback onTap;
  final VoidCallback onTapDate;

  @override
  State<_Plate> createState() => _PlateState();
}

class _PlateState extends State<_Plate> with SingleTickerProviderStateMixin {
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  );

  @override
  void didUpdateWidget(_Plate old) {
    super.didUpdateWidget(old);
    if (widget.wobble != old.wobble && widget.wobble != 0) {
      _shake.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: LayoutBuilder(
        builder: (context, c) {
          final avatar = min(72.0, c.maxHeight * 0.28);
          return Column(
            children: [
              AnimatedScale(
                scale: widget.happy ? 1.15 : 1,
                duration: const Duration(milliseconds: 300),
                curve: Curves.elasticOut,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ClipOval(
                        child: Image.asset(
                          widget.cousin.avatar,
                          width: avatar,
                          height: avatar,
                          fit: BoxFit.cover,
                          excludeFromSemantics: true,
                          errorBuilder: (_, _, _) => SizedBox.square(
                            dimension: avatar,
                            child: const ColoredBox(color: Color(0xFFE4CB98)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        formatNumber(widget.count),
                        style: TextStyle(
                          fontFamily: 'Andika',
                          fontSize: avatar * 0.6,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF7B3F1D),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Expanded(
                child: AnimatedBuilder(
                  animation: _shake,
                  builder: (context, child) => Transform.rotate(
                    angle:
                        sin(_shake.value * pi * 4) * 0.08 * (1 - _shake.value),
                    child: child,
                  ),
                  child: Semantics(
                    button: true,
                    label: l10n.fairSharePlate,
                    child: Material(
                      type: MaterialType.transparency,
                      child: InkWell(
                        key: ValueKey('plate${widget.index}'),
                        customBorder: const OvalBorder(),
                        onTap: widget.onTap,
                        child: PropPicture(
                          asset: propPath('plate'),
                          fallback: const _PlatePainter(),
                          fit: BoxFit.fill,
                          child: FractionallySizedBox(
                            // The cream middle of the painted plate.
                            widthFactor: 0.56,
                            heightFactor: 0.56,
                            child: LayoutBuilder(
                              builder: (context, box) => _dates(
                                plateDateSize(box.biggest, widget.capacity),
                                l10n.fairShareTakeBack,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _dates(double size, String label) => Center(
    child: Wrap(
      alignment: WrapAlignment.center,
      runAlignment: WrapAlignment.center,
      children: [
        for (var j = 0; j < widget.count; j++)
          Semantics(
            button: true,
            label: label,
            child: GestureDetector(
              key: ValueKey('plateDate${widget.index}.$j'),
              behavior: HitTestBehavior.opaque,
              onTap: widget.onTapDate,
              child: SizedBox.square(
                dimension: size,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.elasticOut,
                  builder: (context, t, child) =>
                      Transform.scale(scale: t, child: child),
                  child: const Padding(
                    padding: EdgeInsets.all(2),
                    child: DateFruit(),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// A plain plate, if the picture is missing.
class _PlatePainter extends CustomPainter {
  const _PlatePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final plate = (Offset.zero & size).deflate(4);
    canvas.drawOval(plate, Paint()..color = Colors.white);
    canvas.drawOval(
      plate,
      Paint()
        ..color = const Color(0xFF2B7A9B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6,
    );
  }

  @override
  bool shouldRepaint(_PlatePainter old) => false;
}

/// The dates still to share. Tapping one reminds the child to tap a plate.
class _Tray extends StatelessWidget {
  const _Tray({
    super.key,
    required this.count,
    required this.onTap,
    this.margin = 24,
    this.dateSize = 64,
  });

  final int count;
  final VoidCallback onTap;
  final double margin;
  final double dateSize;

  @override
  Widget build(BuildContext context) => Container(
    margin: EdgeInsets.symmetric(horizontal: margin, vertical: 8),
    decoration: BoxDecoration(
      color: const Color(0xFFE4CB98),
      borderRadius: BorderRadius.circular(32),
    ),
    child: InkWell(
      key: const ValueKey('tray'),
      borderRadius: BorderRadius.circular(32),
      onTap: onTap,
      child: GrowToFit(
        padding: const EdgeInsets.all(8),
        child: Wrap(
          alignment: WrapAlignment.center,
          children: [
            for (var i = 0; i < count; i++)
              Padding(
                padding: const EdgeInsets.all(4),
                child: SizedBox.square(
                  dimension: dateSize,
                  child: const DateFruit(),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
