import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/sounds.dart';
import '../../audio/voice.dart';
import '../../characters/friends.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../profiles/age_band.dart';
import '../../rewards/celebration.dart';
import '../../widgets/answer_feedback.dart';
import '../../widgets/friend_game_bar.dart';
import '../../widgets/picture_art.dart';
import 'spell_it.dart';
import '../../widgets/game_frame.dart';
import '../../widgets/screen_fit.dart';

/// "Spell it" in Letter Garden: a picture and its spoken word; the child
/// taps the letters in order, or drags each to its place. After a miss or
/// two the next letter shows faintly in its slot, so nobody gets stuck.
class SpellItScreen extends StatefulWidget {
  const SpellItScreen({super.key, this.random, this.rounds = 5});

  final Random? random;
  final int rounds;

  @override
  State<SpellItScreen> createState() => _SpellItScreenState();
}

class _SpellItScreenState extends State<SpellItScreen> {
  /// The words are English whatever the app's language.
  static const String _lang = 'en';

  SpellPack? _pack;
  SpellSession? _session;
  String _sessionId = '';
  FriendReaction _reaction = FriendReaction.hello;
  bool _celebrating = false;
  int? _wobbling;
  int _wobbles = 0;
  Timer? _next;

  AppServices get _services => AppServices.of(context);
  AgeBand get _band => _services.settings.ageBand;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _next?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final pack = await SpellPack.load(_lang);
    if (!mounted) return;
    _pack = pack;
    _start();
  }

  void _start() {
    setState(() {
      _sessionId = DateTime.now().microsecondsSinceEpoch.toString();
      _session = SpellSession(
        words: _pack!.words,
        band: _band,
        totalRounds: widget.rounds,
        random: widget.random,
      );
      _celebrating = false;
      _wobbling = null;
      _reaction = _reaction.next(YakoMotion.wave);
    });
    _ask();
  }

  void _say(String text, List<String> clips) =>
      _services.voice.say(Utterance(text, clips: clips), language: _lang);

  String _ui(String key) => 'assets/audio/$_lang/ui/$key.mp3';

  void _ask() {
    final word = _session!.current;
    final l10n = AppLocalizations.of(context);
    _say('${l10n.spellItInstruction} ${word.word}', [
      _ui('spellItInstruction'),
      word.clipAsset(_lang),
    ]);
  }

  void _sayWord() {
    final word = _session!.current;
    _say(word.word, [word.clipAsset(_lang)]);
  }

  void _place(int tile, {int? slot}) {
    final session = _session!;
    final word = session.current;
    final letter = session.tiles[tile];
    // The letter's name, as when spelling aloud: "c, a, t".
    final letterClip = 'assets/audio/$_lang/letter_match/$letter.mp3';
    switch (session.place(tile, slot: slot)) {
      case SpellOutcome.placed:
        _say(letter, [letterClip]);
        setState(() {
          _wobbling = null;
          _reaction = _reaction.next(YakoMotion.giggle);
        });
      case SpellOutcome.wordDone:
        _services.sounds.play(Sfx.correct);
        unawaited(
          _services.db.recordAttempt(
            profileId: _services.settings.activeProfile?.id,
            skillId: _pack!.skillId(word),
            sessionId: _sessionId,
            correct: session.firstTry,
          ),
        );
        final l10n = AppLocalizations.of(context);
        _say('$letter. ${word.word}! ${l10n.praiseWellDone}', [
          letterClip,
          word.clipAsset(_lang),
          _ui('praiseWellDone'),
        ]);
        setState(() {
          _wobbling = null;
          _reaction = _reaction.next(YakoMotion.celebrate);
        });
        _next = Timer(const Duration(milliseconds: 3200), _advance);
      case SpellOutcome.notYet:
        _services.sounds.play(Sfx.tap);
        _say(letter, [letterClip]);
        setState(() {
          _wobbling = tile;
          _wobbles++;
          _reaction = _reaction.next(YakoMotion.encourage);
        });
      case SpellOutcome.ignored:
        break;
    }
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
    setState(() {
      session.next();
      _reaction = _reaction.next(YakoMotion.idle);
    });
    _sayWord();
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    return Scaffold(
      backgroundColor: const Color(0xFFE6F0F3),
      body: SafeArea(
        child: GameFrame.friend(
          friendBar: FriendGameBar(
            friend: Friend.kiki,
            reaction: _reaction,
            onRepeat: _celebrating || session == null || session.isWordDone
                ? null
                : _ask,
          ),
          children: [
            Expanded(
              child: session == null
                  ? const SizedBox.expand()
                  : _celebrating
                  ? PlayAgainButton(onPressed: _start)
                  // English words run left to right.
                  : Directionality(
                      textDirection: TextDirection.ltr,
                      child: _board(session),
                    ),
            ),
            if (session != null)
              RoundStars(
                total: session.totalRounds,
                earned: session.finishedRounds,
              ),
          ],
        ),
      ),
    );
  }

  Widget _board(SpellSession session) {
    final picture = Semantics(
      button: true,
      label: session.current.word,
      excludeSemantics: true,
      child: GestureDetector(
        key: const ValueKey('spellPicture'),
        // Once the word is spelled, let Yako finish saying it.
        onTap: session.isWordDone ? null : _sayWord,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
          ),
          child: LayoutBuilder(
            builder: (context, c) => PictureArt(
              session.current.pictureAsset,
              size: min(c.maxWidth, c.maxHeight),
            ),
          ),
        ),
      ),
    );

    Widget letters(BoxConstraints c, double maxHeight) {
      const gap = 10.0;
      final n = session.tiles.length;
      final size = min(
        (c.maxWidth - (n - 1) * gap) / n,
        (maxHeight - 28) / 2,
      ).clamp(0.0, 140.0);
      Widget row(List<Widget> children) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: gap,
        children: children,
      );
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 28,
        children: [
          row([for (var i = 0; i < n; i++) _slot(session, i, size)]),
          row([for (var i = 0; i < n; i++) _tile(session, i, size)]),
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: LayoutBuilder(
        builder: (context, c) {
          // Wide and short (a phone held sideways): picture beside letters.
          if (c.maxWidth > c.maxHeight * (isShortScreen(context) ? 1.3 : 1.8)) {
            final side = min(c.maxHeight, c.maxWidth * 0.3);
            return Row(
              spacing: 16,
              children: [
                SizedBox.square(dimension: side, child: picture),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, c) => letters(c, c.maxHeight),
                  ),
                ),
              ],
            );
          }
          final side = min(c.maxHeight * 0.45, 320.0);
          return Column(
            children: [
              SizedBox.square(dimension: side, child: picture),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, c) => letters(c, c.maxHeight),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _slot(SpellSession session, int i, double size) {
    final tile = session.slots[i];
    final hint = session.hintSlot == i;
    return DragTarget<int>(
      key: ValueKey('slot$i'),
      onWillAcceptWithDetails: (_) => tile == null,
      onAcceptWithDetails: (d) => _place(d.data, slot: i),
      builder: (context, candidates, _) => AnswerFeedback(
        // A new word starts with fresh cards.
        key: ValueKey('slot${session.roundIndex}.$i'),
        correct: session.isWordDone,
        tickSize: 0,
        child: tile != null
            ? _LetterCard(
                session.tiles[tile],
                size: size,
                color: const Color(0xFFD9A441),
                textColor: Colors.white,
              )
            : _LetterCard(
                hint ? session.current.word[i] : '',
                size: size,
                color: candidates.isNotEmpty
                    ? const Color(0xFFFFF4DC)
                    : Colors.white,
                textColor: YakoColors.ink.withValues(alpha: 0.3),
                border: i == session.nextSlot
                    ? YakoColors.terracotta
                    : YakoColors.sea,
              ),
      ),
    );
  }

  Widget _tile(SpellSession session, int i, double size) {
    // A used letter leaves its place empty, so the others do not move.
    if (session.isUsed(i)) return SizedBox.square(dimension: size);
    final letter = session.tiles[i];
    final card = _LetterCard(
      letter,
      size: size,
      color: YakoColors.sea,
      textColor: Colors.white,
    );
    return Draggable<int>(
      key: ValueKey('tile$i'),
      data: i,
      maxSimultaneousDrags: 1,
      feedback: Material(
        color: Colors.transparent,
        child: Transform.scale(scale: 1.1, child: card),
      ),
      childWhenDragging: Opacity(opacity: 0.3, child: card),
      child: Semantics(
        button: true,
        label: letter,
        excludeSemantics: true,
        child: GestureDetector(
          onTap: () => _place(i),
          child: AnswerFeedback(
            key: ValueKey('tile${session.roundIndex}.$i'),
            wrongs: _wobbling == i ? _wobbles : 0,
            child: card,
          ),
        ),
      ),
    );
  }
}

class _LetterCard extends StatelessWidget {
  const _LetterCard(
    this.letter, {
    required this.size,
    required this.color,
    required this.textColor,
    this.border = Colors.white,
  });

  final String letter;
  final double size;
  final Color color;
  final Color textColor;
  final Color border;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(size * 0.22),
      border: Border.all(color: border, width: 4),
      boxShadow: const [BoxShadow(blurRadius: 5, color: Color(0x33000000))],
    ),
    child: Text(
      letter,
      textScaler: TextScaler.noScaling,
      style: TextStyle(
        fontFamily: 'Andika',
        fontSize: size * 0.55,
        fontWeight: FontWeight.w700,
        color: textColor,
        height: 1.1,
      ),
    ),
  );
}
