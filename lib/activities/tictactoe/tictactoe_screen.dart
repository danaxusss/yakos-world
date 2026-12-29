import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../audio/sounds.dart';
import '../../app/app_services.dart';
import '../../audio/voice.dart';
import '../../characters/friends.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../rewards/celebration.dart';
import '../../widgets/friend_game_bar.dart';
import 'tictactoe.dart';
import '../../widgets/game_frame.dart';
import '../../widgets/players_beside.dart';
import '../../widgets/screen_fit.dart';

/// How long Yako "thinks" before placing its moon.
const Duration yakoThinkTime = Duration(milliseconds: 700);

/// How long a finished board stays in view before the next one.
const Duration boardEndPause = Duration(milliseconds: 2200);

const Color _starColor = Color(0xFFF2B705);
const Color _moonColor = Color(0xFF4A6FD1);

/// "Play with Yako": tic-tac-toe on a 3x3 board against Yako (idea from
/// GCompris "Tic tac toe", written from scratch). The child's marks are
/// stars, Yako's are moons. A draw or a Yako win is never a failure: a
/// friendly "Good game! Again?" and a new board.
class TicTacToeScreen extends StatefulWidget {
  const TicTacToeScreen({super.key, this.random, this.rounds = 3});

  final Random? random;
  final int rounds;

  @override
  State<TicTacToeScreen> createState() => _TicTacToeScreenState();
}

class _TicTacToeScreenState extends State<TicTacToeScreen> {
  TicTacToeSession? _session;
  String _sessionId = '';
  FriendReaction _reaction = FriendReaction.hello;
  bool _celebrating = false;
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
    _session = TicTacToeSession(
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
    final l10n = AppLocalizations.of(context);
    _say(l10n.tictactoeInstruction, 'tictactoeInstruction');
  }

  void _tap(int cell) {
    final session = _session!;
    final outcome = session.play(cell);
    if (outcome == MoveOutcome.ignored) {
      // Every tap gives feedback, even on a taken square.
      _services.sounds.play(Sfx.tap);
      return;
    }
    _services.sounds.play(Sfx.tap);
    setState(() => _reaction = _reaction.next(YakoMotion.giggle));
    if (!_ended(outcome)) {
      setState(() => _reaction = _reaction.next(YakoMotion.think));
      _yako = Timer(yakoThinkTime, _yakoMove);
    }
  }

  void _yakoMove() {
    if (!mounted) return;
    final session = _session!;
    final (cell: _, :outcome) = session.yakoPlay();
    if (outcome == MoveOutcome.ignored) return;
    _services.sounds.play(Sfx.flip);
    setState(() => _reaction = _reaction.next(YakoMotion.idle));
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
        skillId: 'logic.tictactoe',
        sessionId: _sessionId,
        correct: won,
      ),
    );
    if (won) {
      _services.sounds.play(Sfx.correct);
      _say(l10n.tictactoeYouWin, 'tictactoeYouWin');
      setState(() => _reaction = _reaction.next(YakoMotion.celebrate));
    } else {
      // A draw or a quiet Yako win: no "wrong" sound, just a kind word.
      _say(l10n.tictactoeGoodGame, 'tictactoeGoodGame');
      setState(() => _reaction = _reaction.next(YakoMotion.encourage));
    }
    _next = Timer(boardEndPause, _advance);
    return true;
  }

  void _advance() {
    if (!mounted) return;
    final session = _session!;
    if (session.isFinished) {
      final l10n = AppLocalizations.of(context);
      _say(l10n.celebration, 'celebration');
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
    final Widget body;
    if (_celebrating) {
      body = Expanded(
        child: PlayAgainButton(onPressed: () => setState(_start)),
      );
    } else {
      body = Expanded(
        child: Padding(
          padding: EdgeInsets.all(isShortScreen(context) ? 4 : 16),
          child: PlayersBeside(
            players: _Players(yakoTurn: session.isYakoTurn, vertical: true),
            child: _Board(session: session, onTap: _tap),
          ),
        ),
      );
    }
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
            body,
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

/// The child's star and Yako's moon; the one whose turn it is glows.
class _Players extends StatelessWidget {
  const _Players({required this.yakoTurn, this.vertical = false});

  final bool yakoTurn;
  final bool vertical;

  Widget _badge(Widget mark, bool active) => AnimatedContainer(
    duration: const Duration(milliseconds: 250),
    width: 64,
    height: 64,
    margin: vertical
        ? const EdgeInsets.symmetric(vertical: 8)
        : const EdgeInsets.symmetric(horizontal: 16),
    decoration: BoxDecoration(
      color: active ? Colors.white : Colors.white54,
      shape: BoxShape.circle,
      border: Border.all(
        color: active ? const Color(0xFF94694A) : Colors.transparent,
        width: 4,
      ),
    ),
    child: Padding(padding: const EdgeInsets.all(8), child: mark),
  );

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Flex(
      direction: vertical ? Axis.vertical : Axis.horizontal,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _badge(const _StarMark(), !yakoTurn),
        _badge(const _MoonMark(), yakoTurn),
      ],
    ),
  );
}

/// The 3x3 board. Square 0 sits on the start side, so it mirrors in RTL.
class _Board extends StatelessWidget {
  const _Board({required this.session, required this.onTap});

  final TicTacToeSession session;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final board = session.board;
    final line = session.line ?? const <int>[];
    return Center(
      child: AspectRatio(
        aspectRatio: 1,
        // The board fills the free space, so squares stay well above the
        // 72 px touch target.
        child: GridView.count(
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 3,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          children: [
            for (var i = 0; i < 9; i++)
              Semantics(
                button: board[i] == null,
                label: switch (board[i]) {
                  Mark.child => l10n.tictactoeStar,
                  Mark.yako => l10n.tictactoeMoon,
                  null => l10n.tictactoeEmpty,
                },
                child: GestureDetector(
                  key: ValueKey('cell$i'),
                  onTap: () => onTap(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: line.contains(i)
                          ? const Color(0xFFFFF1B8)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: const Color(0x33000000),
                        width: 2,
                      ),
                    ),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      transitionBuilder: (child, animation) =>
                          ScaleTransition(scale: animation, child: child),
                      child: switch (board[i]) {
                        Mark.child => const _StarMark(key: ValueKey('star')),
                        Mark.yako => const _MoonMark(key: ValueKey('moon')),
                        null => const SizedBox.expand(),
                      },
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The child's mark: a golden star.
class _StarMark extends StatelessWidget {
  const _StarMark({super.key});

  @override
  Widget build(BuildContext context) =>
      const FittedBox(child: Icon(Icons.star_rounded, color: _starColor));
}

/// Yako's mark: a blue crescent moon, drawn with code.
class _MoonMark extends StatelessWidget {
  const _MoonMark({super.key});

  @override
  Widget build(BuildContext context) =>
      const CustomPaint(painter: _MoonPainter(), child: SizedBox.expand());
}

class _MoonPainter extends CustomPainter {
  const _MoonPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final r = min(size.width, size.height) / 2 * 0.9;
    final c = size.center(Offset.zero);
    final full = Path()..addOval(Rect.fromCircle(center: c, radius: r));
    final bite = Path()
      ..addOval(
        Rect.fromCircle(
          center: c.translate(r * 0.45, -r * 0.25),
          radius: r * 0.85,
        ),
      );
    canvas.drawPath(
      Path.combine(PathOperation.difference, full, bite),
      Paint()..color = _moonColor,
    );
  }

  @override
  bool shouldRepaint(_MoonPainter oldDelegate) => false;
}
