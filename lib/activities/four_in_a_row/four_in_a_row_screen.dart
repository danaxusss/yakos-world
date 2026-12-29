import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../audio/sounds.dart';
import '../../audio/voice.dart';
import '../../characters/friends.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../rewards/celebration.dart';
import '../../widgets/friend_game_bar.dart';
import '../../widgets/prop_picture.dart';
import 'four_in_a_row.dart';
import '../../widgets/game_frame.dart';
import '../../widgets/players_beside.dart';
import '../../widgets/screen_fit.dart';

/// How long Yako "thinks" before dropping its disc.
const Duration fourThinkTime = Duration(milliseconds: 800);

/// How long a disc takes to fall.
const Duration fourDropTime = Duration(milliseconds: 450);

/// How long a finished board stays in view before the next one.
const Duration fourEndPause = Duration(milliseconds: 2400);

const Color _starColor = Color(0xFFF2B705);
const Color _moonColor = Color(0xFF4A6FD1);
const Color _boardColor = Color(0xFF2B7A9B);

/// "Four in a row with Yako" on a 6x5 board (classic game, written from
/// scratch in the look of "Play with Yako"). The child drops stars, Yako
/// drops moons. A draw or a Yako win ends with a kind word, never a
/// failure screen.
class FourInARowScreen extends StatefulWidget {
  const FourInARowScreen({super.key, this.random, this.rounds = 2});

  final Random? random;
  final int rounds;

  @override
  State<FourInARowScreen> createState() => _FourInARowScreenState();
}

class _FourInARowScreenState extends State<FourInARowScreen> {
  FourInARowSession? _session;
  String _sessionId = '';
  FriendReaction _reaction = FriendReaction.hello;
  bool _celebrating = false;
  int _drops = 0;
  Timer? _yako;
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
    _yako?.cancel();
    _next?.cancel();
    super.dispose();
  }

  void _start() {
    _yako?.cancel();
    _next?.cancel();
    _sessionId = DateTime.now().microsecondsSinceEpoch.toString();
    _session = FourInARowSession(
      band: _services.settings.ageBand,
      totalRounds: widget.rounds,
      random: widget.random,
    );
    _celebrating = false;
    _reaction = _reaction.next(YakoMotion.wave);
    _ask();
  }

  void _say(String text, String key) => _services.voice.say(
    Utterance(text, clips: ['assets/audio/$_lang/ui/$key.mp3']),
    language: _lang,
  );

  void _ask() {
    if (_session == null || _celebrating) return;
    _say(
      AppLocalizations.of(context).fourInARowInstruction,
      'fourInARowInstruction',
    );
  }

  void _tap(int column) {
    final session = _session!;
    final outcome = session.play(column);
    // Every tap gives feedback, even on a full column or Yako's turn.
    _services.sounds.play(Sfx.tap);
    if (outcome == MoveOutcome.ignored) return;
    setState(() {
      _drops++;
      _reaction = _reaction.next(YakoMotion.giggle);
    });
    if (!_ended(outcome)) {
      setState(() => _reaction = _reaction.next(YakoMotion.think));
      _yako = Timer(fourThinkTime, _yakoMove);
    }
  }

  void _yakoMove() {
    if (!mounted) return;
    final (column: _, :outcome) = _session!.yakoPlay();
    if (outcome == MoveOutcome.ignored) return;
    _services.sounds.play(Sfx.flip);
    setState(() {
      _drops++;
      _reaction = _reaction.next(YakoMotion.idle);
    });
    _ended(outcome);
  }

  /// Handles the end of a board; returns false while it goes on.
  bool _ended(MoveOutcome outcome) {
    if (outcome == MoveOutcome.placed) return false;
    final l10n = AppLocalizations.of(context);
    final won = outcome == MoveOutcome.childWon;
    unawaited(
      _services.db.recordAttempt(
        profileId: _profileId,
        skillId: 'logic.four_in_a_row',
        sessionId: _sessionId,
        correct: won,
      ),
    );
    if (won) {
      _services.sounds.play(Sfx.correct);
      _say(l10n.fourInARowYouWin, 'fourInARowYouWin');
      setState(() => _reaction = _reaction.next(YakoMotion.celebrate));
    } else {
      // A draw or a quiet Yako win: no "wrong" sound, just a kind word.
      _say(l10n.fourInARowGoodGame, 'fourInARowGoodGame');
      setState(() => _reaction = _reaction.next(YakoMotion.encourage));
    }
    _next = Timer(fourEndPause, _advance);
    return true;
  }

  void _advance() {
    if (!mounted) return;
    final session = _session!;
    if (session.isFinished) {
      _say(AppLocalizations.of(context).celebration, 'celebration');
      unawaited(celebrateFinish(context));
      setState(() {
        _celebrating = true;
        _reaction = _reaction.next(YakoMotion.celebrate);
      });
      return;
    }
    setState(() {
      session.next();
      _reaction = _reaction.next(YakoMotion.idle);
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = _session!;
    return Scaffold(
      backgroundColor: const Color(0xFFEAF0FA),
      body: SafeArea(
        child: GameFrame.friend(
          friendBar: FriendGameBar(
            friend: Friend.qonfod,
            reaction: _reaction,
            friendHeight: 100,
            onRepeat: _celebrating ? null : _ask,
          ),
          children: [
            if (!_celebrating && !isShortScreen(context))
              _Players(yakoTurn: session.isYakoTurn),
            Expanded(
              child: _celebrating
                  ? PlayAgainButton(onPressed: () => setState(_start))
                  : Padding(
                      padding: EdgeInsets.all(isShortScreen(context) ? 4 : 12),
                      child: PlayersBeside(
                        players: _Players(
                          yakoTurn: session.isYakoTurn,
                          vertical: true,
                        ),
                        child: _Board(
                          session: session,
                          drops: _drops,
                          onTap: _tap,
                        ),
                      ),
                    ),
            ),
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

/// The child's star disc and Yako's moon disc; the one whose turn it is
/// glows.
class _Players extends StatelessWidget {
  const _Players({required this.yakoTurn, this.vertical = false});

  final bool yakoTurn;
  final bool vertical;

  Widget _badge(Mark mark, bool active) => AnimatedContainer(
    duration: const Duration(milliseconds: 250),
    width: 64,
    height: 64,
    margin: vertical
        ? const EdgeInsets.symmetric(vertical: 8)
        : const EdgeInsets.symmetric(horizontal: 16),
    padding: const EdgeInsets.all(6),
    decoration: BoxDecoration(
      color: active ? Colors.white : Colors.white54,
      shape: BoxShape.circle,
      border: Border.all(
        color: active ? const Color(0xFF94694A) : Colors.transparent,
        width: 4,
      ),
    ),
    child: _Disc(mark: mark),
  );

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Flex(
      direction: vertical ? Axis.vertical : Axis.horizontal,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [_badge(Mark.child, !yakoTurn), _badge(Mark.yako, yakoTurn)],
    ),
  );
}

/// The upright 6x5 board. Each whole column is one big tap target. Column
/// 0 sits on the start side, so the board mirrors in RTL.
class _Board extends StatelessWidget {
  const _Board({
    required this.session,
    required this.drops,
    required this.onTap,
  });

  final FourInARowSession session;
  final int drops;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final board = session.board;
    final line = session.line ?? const <int>[];
    return Center(
      child: AspectRatio(
        aspectRatio: fourColumns / fourRows,
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _boardColor,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            children: [
              for (var c = 0; c < fourColumns; c++)
                Expanded(
                  child: Semantics(
                    button: true,
                    label: l10n.fourInARowColumn(c + 1),
                    child: GestureDetector(
                      key: ValueKey('column$c'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onTap(c),
                      child: Column(
                        children: [
                          for (var r = 0; r < fourRows; r++)
                            Expanded(
                              child: _Hole(
                                mark: board[r * fourColumns + c],
                                row: r,
                                glowing: line.contains(r * fourColumns + c),
                                dropKey: session.lastCell == r * fourColumns + c
                                    ? drops
                                    : null,
                              ),
                            ),
                        ],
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

/// One hole of the board, empty or holding a disc. The newest disc falls
/// in from above the board.
class _Hole extends StatelessWidget {
  const _Hole({
    required this.mark,
    required this.row,
    required this.glowing,
    required this.dropKey,
  });

  final Mark? mark;
  final int row;
  final bool glowing;

  /// Non-null for the disc that was just dropped.
  final int? dropKey;

  @override
  Widget build(BuildContext context) {
    final mark = this.mark;
    Widget disc = mark == null ? const SizedBox.expand() : _Disc(mark: mark);
    if (mark != null && dropKey != null) {
      disc = TweenAnimationBuilder<double>(
        key: ValueKey('drop$dropKey'),
        tween: Tween(begin: -(row + 1).toDouble(), end: 0),
        duration: fourDropTime,
        curve: Curves.bounceOut,
        builder: (context, dy, child) =>
            FractionalTranslation(translation: Offset(0, dy), child: child),
        child: disc,
      );
    }
    return Padding(
      padding: const EdgeInsets.all(4),
      child: AspectRatio(
        aspectRatio: 1,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: glowing ? const Color(0xFFFFF1B8) : const Color(0xFFEAF0FA),
            shape: BoxShape.circle,
          ),
          child: disc,
        ),
      ),
    );
  }
}

/// A disc: the child's golden star disc or Yako's blue moon disc.
class _Disc extends StatelessWidget {
  const _Disc({required this.mark});

  final Mark mark;

  @override
  Widget build(BuildContext context) => PropPicture(
    asset: propPath(mark == Mark.child ? 'disc_star' : 'disc_moon'),
    fallback: _DiscPainter(mark),
  );
}

class _DiscPainter extends CustomPainter {
  const _DiscPainter(this.mark);

  final Mark mark;

  @override
  void paint(Canvas canvas, Size size) {
    final r = min(size.width, size.height) / 2;
    final c = size.center(Offset.zero);
    final base = mark == Mark.child ? _starColor : _moonColor;
    canvas.drawCircle(c, r, Paint()..color = base);
    canvas.drawCircle(
      c,
      r * 0.82,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.08,
    );
    final ink = Paint()..color = Colors.white;
    if (mark == Mark.child) {
      final star = Path();
      for (var i = 0; i < 10; i++) {
        final radius = i.isEven ? r * 0.55 : r * 0.24;
        final a = -pi / 2 + i * pi / 5;
        final p = c + Offset(cos(a), sin(a)) * radius;
        i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(star..close(), ink);
    } else {
      final m = r * 0.55;
      final full = Path()..addOval(Rect.fromCircle(center: c, radius: m));
      final bite = Path()
        ..addOval(
          Rect.fromCircle(
            center: c.translate(m * 0.45, -m * 0.25),
            radius: m * 0.85,
          ),
        );
      canvas.drawPath(Path.combine(PathOperation.difference, full, bite), ink);
    }
  }

  @override
  bool shouldRepaint(_DiscPainter oldDelegate) => oldDelegate.mark != mark;
}
