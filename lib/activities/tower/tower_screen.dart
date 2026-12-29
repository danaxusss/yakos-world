import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../audio/sounds.dart';
import '../../audio/voice.dart';
import '../../characters/friends.dart';
import '../../content/numerals.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../profiles/age_band.dart';
import '../../rewards/celebration.dart';
import '../../widgets/friend_game_bar.dart';
import 'tower.dart';
import '../../widgets/game_frame.dart';

/// One colour per disc size, smallest first.
const List<Color> discColors = [
  Color(0xFFE63946),
  Color(0xFFF4A261),
  Color(0xFFF2B705),
  Color(0xFF2A9D8F),
  Color(0xFF457B9D),
];

const Color _wood = Color(0xFF8D5A3B);
const Color _starColor = Color(0xFFF2B705);

/// "Stack the tower" in Logic Forest: move coloured discs between three
/// pegs, one at a time, never a big one on a small one (idea from the
/// Tower of Hanoi and GCompris "Simplified Tower of Hanoi", written from
/// scratch). Ages 3–6 copy a small tower picture; ages 6–8 move a whole
/// tower to the star peg. A refused move only wobbles.
class TowerScreen extends StatefulWidget {
  const TowerScreen({super.key, this.random, this.rounds});

  final Random? random;
  final int? rounds;

  @override
  State<TowerScreen> createState() => _TowerScreenState();
}

class _TowerScreenState extends State<TowerScreen> {
  TowerSession? _session;
  String _sessionId = '';
  FriendReaction _reaction = FriendReaction.hello;
  bool _celebrating = false;
  int _wobble = 0;
  int? _wobblePeg;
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
    _next?.cancel();
    _sessionId = DateTime.now().microsecondsSinceEpoch.toString();
    _session = TowerSession(
      band: _services.settings.ageBand,
      totalRounds: widget.rounds,
      random: widget.random,
    );
    _celebrating = false;
    _wobblePeg = null;
    _reaction = _reaction.next(YakoMotion.wave);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _ask();
    });
  }

  void _say(String text, String key) => _services.voice.say(
    Utterance(text, clips: ['assets/audio/$_lang/ui/$key.mp3']),
    language: _lang,
  );

  void _ask() {
    final session = _session;
    if (session == null || _celebrating) return;
    final l10n = AppLocalizations.of(context);
    if (session.mode == TowerMode.classic) {
      _say(l10n.towerMoveInstruction, 'towerMoveInstruction');
    } else {
      _say(l10n.towerCopyInstruction, 'towerCopyInstruction');
    }
  }

  void _handle(TowerOutcome outcome, int peg) {
    final l10n = AppLocalizations.of(context);
    switch (outcome) {
      case TowerOutcome.lifted:
      case TowerOutcome.putBack:
      case TowerOutcome.ignored:
        _services.sounds.play(Sfx.tap);
        setState(() => _wobblePeg = null);
      case TowerOutcome.moved:
        _services.sounds.play(Sfx.whoosh);
        setState(() {
          _wobblePeg = null;
          _reaction = _reaction.next(YakoMotion.giggle);
        });
      case TowerOutcome.refused:
        // A soft sound and a wobble, never a failure.
        _services.sounds.play(Sfx.tryAgain);
        _say(l10n.towerTooBig, 'towerTooBig');
        setState(() {
          _wobblePeg = peg;
          _wobble++;
          _reaction = _reaction.next(YakoMotion.encourage);
        });
      case TowerOutcome.solved:
        _solved();
    }
  }

  void _tapPeg(int peg) => _handle(_session!.tapPeg(peg), peg);

  void _drop(int from, int to) => _handle(_session!.move(from, to), to);

  void _solved() {
    final session = _session!;
    final l10n = AppLocalizations.of(context);
    _services.sounds.play(Sfx.correct);
    unawaited(
      _services.db.recordAttempt(
        profileId: _profileId,
        skillId: 'logic.tower.${session.mode.name}.${session.discCount}',
        sessionId: _sessionId,
        correct: session.firstTry,
      ),
    );
    _say(l10n.towerBuilt, 'towerBuilt');
    setState(() {
      _wobblePeg = null;
      _reaction = _reaction.next(YakoMotion.celebrate);
    });
    _next = Timer(const Duration(milliseconds: 2400), _advance);
  }

  void _advance() {
    if (!mounted) return;
    final session = _session!;
    if (session.isFinished) {
      final l10n = AppLocalizations.of(context);
      _services.voice.say(
        Utterance(
          l10n.celebration,
          clips: ['assets/audio/$_lang/ui/celebration.mp3'],
        ),
        language: _lang,
      );
      unawaited(celebrateFinish(context));
      setState(() {
        _celebrating = true;
        _reaction = _reaction.next(YakoMotion.celebrate);
      });
      return;
    }
    final mode = session.mode;
    session.next();
    setState(() {
      _wobblePeg = null;
      _reaction = _reaction.next(YakoMotion.idle);
    });
    if (session.mode != mode) _ask();
  }

  @override
  Widget build(BuildContext context) {
    final session = _session!;
    final l10n = AppLocalizations.of(context);
    final short = MediaQuery.sizeOf(context).height < 560;
    final young =
        _services.settings.ageBand.index <= AgeBand.curiousMinds.index;
    return Scaffold(
      backgroundColor: const Color(0xFFE9F0D8),
      body: SafeArea(
        child: GameFrame.friend(
          friendBar: FriendGameBar(
            friend: Friend.qonfod,
            reaction: _reaction,
            friendHeight: short ? 64 : 110,
            onRepeat: _celebrating ? null : _ask,
          ),
          children: [
            if (_celebrating)
              Expanded(
                child: PlayAgainButton(onPressed: () => setState(_start)),
              )
            else ...[
              Semantics(
                label: l10n.towerGoal,
                image: true,
                child: Container(
                  key: const ValueKey('towerGoal'),
                  height: short ? 64 : 104,
                  margin: const EdgeInsets.symmetric(horizontal: 48),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  constraints: const BoxConstraints(maxWidth: 420),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _starColor, width: 4),
                  ),
                  child: ExcludeSemantics(
                    child: Row(
                      children: [
                        for (var i = 0; i < pegCount; i++)
                          Expanded(
                            child: _PegView(
                              discs: session.target[i],
                              maxDisc: session.discCount,
                              small: true,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                  child: Row(
                    key: ValueKey('pegs${session.roundIndex}'),
                    children: [
                      for (var i = 0; i < pegCount; i++)
                        Expanded(
                          child: _PegSlot(
                            index: i,
                            session: session,
                            label: l10n.towerPeg(formatNumber(i + 1)),
                            star:
                                session.mode == TowerMode.classic &&
                                i == session.starPeg,
                            minDiscHeight: young ? 56 : 44,
                            wobble: _wobblePeg == i ? _wobble : 0,
                            onTap: () => _tapPeg(i),
                            onDrop: (from) => _drop(from, i),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
            RoundStars(
              total: session.totalRounds,
              earned: session.finishedRounds,
            ),
          ],
        ),
      ),
    );
  }
}

/// A disc of [size] for a tower of [maxDisc] discs, as wide as the share of
/// [width] its size calls for.
class TowerDisc extends StatelessWidget {
  const TowerDisc({
    super.key,
    required this.size,
    required this.maxDisc,
    required this.width,
    required this.height,
  });

  final int size;
  final int maxDisc;
  final double width;
  final double height;

  static double widthFor(int size, int maxDisc, double width) =>
      width * (0.3 + 0.65 * size / max(1, maxDisc));

  @override
  Widget build(BuildContext context) => Container(
    width: widthFor(size, maxDisc, width),
    height: height,
    decoration: BoxDecoration(
      color: discColors[(size - 1) % discColors.length],
      borderRadius: BorderRadius.circular(height / 2),
      border: Border.all(color: Colors.black26, width: height > 20 ? 3 : 1),
    ),
  );
}

/// A peg with its discs, bottom up. [lifted] floats the top disc above.
class _PegView extends StatelessWidget {
  const _PegView({
    required this.discs,
    required this.maxDisc,
    this.small = false,
    this.lifted = false,
    this.minDiscHeight = 44,
    this.topDisc,
  });

  final List<int> discs;
  final int maxDisc;
  final bool small;
  final bool lifted;
  final double minDiscHeight;

  /// Wraps the top disc, e.g. to make it draggable.
  final Widget Function(Widget disc, double width, double height)? topDisc;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final base = small ? 4.0 : 14.0;
      // Room for every disc plus one lifted above the pole.
      final discH = small
          ? max(4.0, (c.maxHeight - base) / (maxDisc + 0.5))
          : min(
              64.0,
              max(minDiscHeight * 0.6, (c.maxHeight - base) / (maxDisc + 2)),
            );
      final poleH = min(c.maxHeight - base, discH * (maxDisc + 0.6));
      final children = <Widget>[
        // Pole and base.
        Positioned(
          bottom: base,
          child: Container(
            width: small ? 4 : 12,
            height: poleH,
            decoration: BoxDecoration(
              color: _wood,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        ),
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: Container(
            height: base,
            decoration: BoxDecoration(
              color: _wood,
              borderRadius: BorderRadius.circular(base / 2),
            ),
          ),
        ),
      ];
      for (var j = 0; j < discs.length; j++) {
        final top = j == discs.length - 1;
        // A lifted disc floats just above the pole.
        final bottom = top && lifted
            ? min(c.maxHeight - discH, base + poleH + 8)
            : base + j * discH;
        Widget disc = TowerDisc(
          key: ValueKey('disc${discs[j]}'),
          size: discs[j],
          maxDisc: maxDisc,
          width: c.maxWidth,
          height: discH - (small ? 1 : 2),
        );
        if (top && topDisc != null) {
          disc = topDisc!(disc, c.maxWidth, discH - 2);
        }
        children.add(
          AnimatedPositioned(
            key: ValueKey('slot${discs[j]}'),
            duration: const Duration(milliseconds: 180),
            bottom: bottom,
            child: disc,
          ),
        );
      }
      return Stack(
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.none,
        children: children,
      );
    },
  );
}

/// A whole peg column: tap anywhere on it to lift or drop a disc, or drag
/// its top disc to another column.
class _PegSlot extends StatefulWidget {
  const _PegSlot({
    required this.index,
    required this.session,
    required this.label,
    required this.star,
    required this.minDiscHeight,
    required this.wobble,
    required this.onTap,
    required this.onDrop,
  });

  final int index;
  final TowerSession session;
  final String label;
  final bool star;
  final double minDiscHeight;
  final int wobble;
  final VoidCallback onTap;
  final ValueChanged<int> onDrop;

  @override
  State<_PegSlot> createState() => _PegSlotState();
}

class _PegSlotState extends State<_PegSlot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  );

  @override
  void didUpdateWidget(_PegSlot old) {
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
    final session = widget.session;
    final discs = session.pegs[widget.index];
    final lifted = session.lifted == widget.index;
    return DragTarget<int>(
      onWillAcceptWithDetails: (_) => true,
      onAcceptWithDetails: (d) => widget.onDrop(d.data),
      builder: (context, candidates, _) => Semantics(
        button: true,
        label: widget.label,
        child: GestureDetector(
          key: ValueKey('peg${widget.index}'),
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: candidates.isNotEmpty || lifted
                  ? Colors.white.withValues(alpha: 0.6)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              children: [
                SizedBox(
                  height: 40,
                  child: widget.star
                      ? const Icon(
                          Icons.star_rounded,
                          color: _starColor,
                          size: 40,
                        )
                      : null,
                ),
                Expanded(
                  child: AnimatedBuilder(
                    animation: _shake,
                    builder: (context, child) => Transform.translate(
                      offset: Offset(
                        sin(_shake.value * pi * 4) * 10 * (1 - _shake.value),
                        0,
                      ),
                      child: child,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
                      child: _PegView(
                        discs: discs,
                        maxDisc: session.discCount,
                        lifted: lifted,
                        minDiscHeight: widget.minDiscHeight,
                        topDisc: session.isSolved
                            ? null
                            : (disc, width, height) => Draggable<int>(
                                data: widget.index,
                                feedback: Material(
                                  type: MaterialType.transparency,
                                  child: TowerDisc(
                                    size: discs.last,
                                    maxDisc: session.discCount,
                                    width: width,
                                    height: height,
                                  ),
                                ),
                                childWhenDragging: Opacity(
                                  opacity: 0.3,
                                  child: disc,
                                ),
                                child: disc,
                              ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
