import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../audio/sounds.dart';
import '../../audio/voice.dart';
import '../../characters/friends.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../rewards/celebration.dart';
import '../../widgets/answer_feedback.dart';
import '../../widgets/friend_game_bar.dart';
import '../../widgets/picture_art.dart';
import '../../widgets/screen_fit.dart';
import 'rhyme_pairs.dart';
import '../../widgets/game_frame.dart';

/// One colour per pair found, so the two rhyming cards belong together.
const List<Color> rhymeColors = [
  Color(0xFFC94F6D),
  Color(0xFF2B7A9B),
  Color(0xFFB8651B),
  Color(0xFF6B5CA5),
];

/// "Rhyme pairs" in Letter Garden (English, ages 4–8): every card says its
/// word; tap two that rhyme, like cat and hat. Found pairs show their words
/// with the rhyming end in colour. A wrong try only wobbles.
class RhymePairsScreen extends StatefulWidget {
  const RhymePairsScreen({super.key, this.random});

  final Random? random;

  @override
  State<RhymePairsScreen> createState() => _RhymePairsScreenState();
}

class _RhymePairsScreenState extends State<RhymePairsScreen> {
  RhymePairsPack? _pack;
  RhymePairsSession? _session;
  String _sessionId = '';
  FriendReaction _reaction = FriendReaction.hello;
  bool _celebrating = false;
  Timer? _next;
  final Map<int, int> _wobbles = {};

  /// Pair ids in the order they were found, for their colours.
  final List<String> _found = [];

  AppServices get _services => AppServices.of(context);

  @override
  void initState() {
    super.initState();
    RhymePairsPack.load().then((pack) {
      if (!mounted) return;
      _pack = pack;
      _start();
    });
  }

  @override
  void dispose() {
    _next?.cancel();
    super.dispose();
  }

  void _say(String text, List<String> clips) => _services.voice.say(
    Utterance(text, clips: clips),
    language: _pack!.language,
  );

  String _ui(String key) => 'assets/audio/${_pack!.language}/ui/$key.mp3';

  void _start() {
    setState(() {
      _sessionId = DateTime.now().microsecondsSinceEpoch.toString();
      _session = RhymePairsSession(
        pairs: _pack!.pairs,
        rounds: rhymeRoundsFor(_services.settings.ageBand),
        random: widget.random,
      );
      _celebrating = false;
      _wobbles.clear();
      _found.clear();
      _reaction = _reaction.next(YakoMotion.wave);
    });
    _ask();
  }

  void _ask() {
    if (_celebrating) return;
    _say(AppLocalizations.of(context).rhymePairsInstruction, [
      _ui('rhymePairsInstruction'),
    ]);
  }

  void _tap(int index) {
    final session = _session!;
    final pack = _pack!;
    final l10n = AppLocalizations.of(context);
    final card = session.cards[index];
    final word = card.word;
    final first = session.picked;
    switch (session.tap(index)) {
      case RhymeOutcome.picked:
      case RhymeOutcome.repeated:
      case RhymeOutcome.ignored:
        // Every tap says the word, also on pairs already found.
        _say(word.word, [pack.clip(word)]);
      case RhymeOutcome.different:
        _services.sounds.play(Sfx.tryAgain);
        final other = session.cards[first!].word;
        _say('${other.word}, ${word.word}. ${l10n.rhymePairsNoMatch}', [
          pack.clip(other),
          pack.clip(word),
          _ui('rhymePairsNoMatch'),
        ]);
        _wobbles[index] = (_wobbles[index] ?? 0) + 1;
        _reaction = _reaction.next(YakoMotion.encourage);
      case RhymeOutcome.matched:
        _services.sounds.play(Sfx.correct);
        unawaited(
          _services.db.recordAttempt(
            profileId: _services.settings.activeProfile?.id,
            skillId: pack.skillId(card.pair),
            sessionId: _sessionId,
            correct: session.firstTry(card.pair),
          ),
        );
        final other = session.cards[first!].word;
        _say('${other.word}, ${word.word}. ${l10n.rhymePairsMatch}', [
          pack.clip(other),
          pack.clip(word),
          _ui('rhymePairsMatch'),
        ]);
        _found.add(card.pair.id);
        _reaction = _reaction.next(YakoMotion.celebrate);
        if (session.isRoundDone) {
          // Long enough to hear both words and see how they end.
          _next = Timer(const Duration(milliseconds: 3800), _advance);
        }
    }
    setState(() {});
  }

  void _advance() {
    if (!mounted) return;
    final session = _session!;
    if (session.isFinished) {
      _say(AppLocalizations.of(context).celebration, [_ui('celebration')]);
      unawaited(celebrateFinish(context));
      setState(() {
        _celebrating = true;
        _reaction = _reaction.next(YakoMotion.celebrate);
      });
      return;
    }
    session.next();
    setState(() {
      _wobbles.clear();
      _found.clear();
      _reaction = _reaction.next(YakoMotion.idle);
    });
    _ask();
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    return Scaffold(
      backgroundColor: const Color(0xFFE3F0F5),
      body: SafeArea(
        child: session == null
            ? const Center(child: CircularProgressIndicator())
            : GameFrame.friend(
                friendBar: FriendGameBar(
                  friend: Friend.kiki,
                  reaction: _reaction,
                  onRepeat: _celebrating ? null : _ask,
                ),
                children: [
                  Expanded(
                    child: _celebrating
                        ? PlayAgainButton(onPressed: _start)
                        : _board(session),
                  ),
                  RoundStars(
                    total: session.rounds.length,
                    earned: session.finishedRounds,
                  ),
                ],
              ),
      ),
    );
  }

  Widget _board(RhymePairsSession session) {
    final gap = isShortScreen(context) ? 10.0 : 24.0;
    return Padding(
      padding: EdgeInsets.all(gap),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final grid = fitCardGrid(
            count: session.cards.length,
            area: constraints.biggest,
            gap: gap,
            maxSide: 240,
          );
          return Center(
            child: SizedBox(
              width: grid.width(gap),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final (i, card) in session.cards.indexed)
                    SizedBox.square(
                      key: ValueKey('${session.roundIndex}/${card.word.word}'),
                      dimension: grid.side,
                      child: AnswerFeedback(
                        correct: session.isMatched(card),
                        wrongs: _wobbles[i] ?? 0,
                        child: RhymeCardView(
                          side: grid.side,
                          word: card.word,
                          picked: session.picked == i,
                          color: session.isMatched(card)
                              ? rhymeColors[_found.indexOf(card.pair.id) %
                                    rhymeColors.length]
                              : null,
                          onTap: () => _tap(i),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// A picture card. Lifts with a golden frame while [picked]; once its rhyme
/// is found ([color] set) it shows the word with the rhyming end coloured.
class RhymeCardView extends StatelessWidget {
  const RhymeCardView({
    super.key,
    required this.word,
    required this.side,
    required this.onTap,
    this.picked = false,
    this.color,
  });

  final RhymeWord word;

  /// Width and height of the card.
  final double side;
  final VoidCallback onTap;
  final bool picked;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final color = this.color;
    return Semantics(
      button: true,
      selected: picked,
      label: word.word,
      child: AnimatedScale(
        scale: picked ? 1.06 : 1,
        duration: const Duration(milliseconds: 200),
        child: Material(
          color: picked ? const Color(0xFFFFF4D6) : Colors.white,
          elevation: picked ? 10 : 3,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
            side: BorderSide(
              color: color ?? (picked ? const Color(0xFFF2B705) : Colors.white),
              width: 6,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ExcludeSemantics(
              child: SizedBox.square(
                dimension: side,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    PictureArt(
                      word.picture,
                      size: side * (color == null ? 0.78 : 0.62),
                    ),
                    if (color != null)
                      SizedBox(
                        height: side * 0.24,
                        child: FittedBox(
                          child: Text.rich(
                            TextSpan(
                              text: word.start,
                              children: [
                                TextSpan(
                                  text: word.ending,
                                  style: TextStyle(color: color),
                                ),
                              ],
                            ),
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(
                              fontFamily: 'Andika',
                              fontSize: 40,
                              height: 1.2,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF3B2A20),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
