import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/sounds.dart';
import '../../audio/voice.dart';
import '../../characters/friends.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../rewards/celebration.dart';
import '../../widgets/answer_feedback.dart';
import '../../widgets/friend_game_bar.dart';
import '../../widgets/motion_prefs.dart';
import 'build_word.dart';
import '../../widgets/game_frame.dart';

const Color _gold = Color(0xFFD9A441);

/// "Build the word" in Letter Garden (Arabic, ages 4–8): drag or tap the
/// letters, first letter first, and they join into the word of the picture.
class BuildWordScreen extends StatefulWidget {
  const BuildWordScreen({super.key, this.random});

  final Random? random;

  @override
  State<BuildWordScreen> createState() => _BuildWordScreenState();
}

class _BuildWordScreenState extends State<BuildWordScreen> {
  BuildWordPack? _pack;
  BuildWordSession? _session;
  String _sessionId = '';
  FriendReaction _reaction = FriendReaction.hello;
  bool _celebrating = false;

  /// Goes up on each wrong letter, per tile, to wobble it.
  final Map<int, int> _wobbles = {};
  Timer? _next;

  AppServices get _services => AppServices.of(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_pack != null) return;
    BuildWordPack.load().then((pack) {
      if (!mounted || _pack != null) return;
      _pack = pack;
      _start();
    });
  }

  @override
  void dispose() {
    _next?.cancel();
    super.dispose();
  }

  void _start() {
    setState(() {
      _sessionId = DateTime.now().microsecondsSinceEpoch.toString();
      _session = BuildWordSession(
        pack: _pack!,
        level: BuildWordLevel.of(_services.settings.ageBand),
        random: widget.random,
      );
      _celebrating = false;
      _wobbles.clear();
      _reaction = _reaction.next(YakoMotion.wave);
    });
    _ask();
  }

  // The words are Arabic whatever the app's language.
  void _say(String text, List<String> clips) =>
      _services.voice.say(Utterance(text, clips: clips), language: 'ar');

  String _ui(String key) => 'assets/audio/ar/ui/$key.mp3';

  void _ask() {
    final word = _session!.word;
    final l10n = AppLocalizations.of(context);
    _say('${l10n.buildWordInstruction} ${word.word}', [
      _ui('buildWordInstruction'),
      word.clip,
    ]);
  }

  void _sayWord() {
    final word = _session!.word;
    _say(word.word, [word.clip]);
  }

  void _place(LetterTile tile) {
    final session = _session!;
    final l10n = AppLocalizations.of(context);
    final name = _pack!.letters[tile.letter]!;
    final outcome = session.place(tile);
    switch (outcome) {
      case PlaceOutcome.joined:
        _services.sounds.play(Sfx.tap);
        _say(name.say, [name.clip]);
        _reaction = _reaction.next(YakoMotion.giggle);
      case PlaceOutcome.finished:
        _services.sounds.play(Sfx.correct);
        unawaited(
          _services.db.recordAttempt(
            profileId: _services.settings.activeProfile?.id,
            skillId: 'ar.build_word.${session.word.id}',
            sessionId: _sessionId,
            correct: session.misses == 0,
          ),
        );
        _say('${name.say}. ${session.word.word}! ${l10n.praiseGreat}', [
          name.clip,
          session.word.clip,
          _ui('praiseGreat'),
        ]);
        _reaction = _reaction.next(YakoMotion.celebrate);
        _next = Timer(const Duration(milliseconds: 3600), _advance);
      case PlaceOutcome.notThisOne:
        // The letter goes back to the tray and says its name.
        _services.sounds.play(Sfx.tryAgain);
        _say(name.say, [name.clip]);
        _wobbles[tile.id] = (_wobbles[tile.id] ?? 0) + 1;
        _reaction = _reaction.next(YakoMotion.think);
      case PlaceOutcome.ignored:
        return;
    }
    setState(() {});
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
        _reaction = _reaction.next(YakoMotion.celebrate);
      });
      return;
    }
    setState(() {
      session.next();
      _wobbles.clear();
      _reaction = _reaction.next(YakoMotion.idle);
    });
    _ask();
  }

  /// Below this height (a phone on its side) everything gets tighter.
  static const double shortScreen = 520;

  @override
  Widget build(BuildContext context) {
    final session = _session;
    final short = MediaQuery.sizeOf(context).height < shortScreen;
    return Scaffold(
      body: SafeArea(
        child: session == null
            // Content loads from the app bundle in a blink: no spinner.
            ? const SizedBox.expand()
            : GameFrame.friend(
                friendBar: FriendGameBar(
                  friend: Friend.kiki,
                  reaction: _reaction,
                  friendHeight: short ? 72 : 120,
                  onRepeat: _celebrating ? null : _ask,
                ),
                children: [
                  if (_celebrating)
                    Expanded(child: PlayAgainButton(onPressed: _start))
                  else ...[
                    Expanded(
                      flex: 3,
                      child: _WordCard(
                        session: session,
                        onDrop: _place,
                        onTapPicture: _sayWord,
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: _Tray(
                        session: session,
                        wobbles: _wobbles,
                        onTap: _place,
                      ),
                    ),
                  ],
                  if (!short)
                    RoundStars(
                      total: session.words.length,
                      earned: session.finishedRounds,
                    ),
                ],
              ),
      ),
    );
  }
}

/// The picture and, beside it, the word being joined. Letters can be dropped
/// anywhere on it.
class _WordCard extends StatelessWidget {
  const _WordCard({
    required this.session,
    required this.onDrop,
    required this.onTapPicture,
  });

  final BuildWordSession session;
  final void Function(LetterTile tile) onDrop;
  final VoidCallback onTapPicture;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final word = session.word;
    return DragTarget<LetterTile>(
      onWillAcceptWithDetails: (_) => !session.isBuilt,
      onAcceptWithDetails: (details) => onDrop(details.data),
      builder: (context, candidates, _) {
        final hovering = candidates.isNotEmpty;
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.all(12),
          constraints: const BoxConstraints(maxWidth: 900),
          decoration: BoxDecoration(
            color: hovering ? const Color(0xFFFFF4DC) : Colors.white,
            borderRadius: BorderRadius.circular(32),
            border: Border.all(
              color: session.isBuilt || hovering ? _gold : YakoColors.sea,
              width: 5,
            ),
          ),
          child: LayoutBuilder(
            builder: (context, c) {
              final picture = Semantics(
                button: true,
                label: word.word,
                child: GestureDetector(
                  onTap: onTapPicture,
                  child: AnswerFeedback(
                    key: ValueKey('picture${session.round}'),
                    correct: session.isBuilt,
                    child: Image.asset(
                      word.picture,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.medium,
                      excludeFromSemantics: true,
                      errorBuilder: (_, _, _) =>
                          const Icon(Icons.image_rounded, size: 96),
                    ),
                  ),
                ),
              );
              final text = Semantics(
                label: l10n.buildWordDrop,
                value: word.built(session.placed),
                excludeSemantics: true,
                child: SizedBox.expand(
                  child: FittedBox(child: _JoiningWord(session: session)),
                ),
              );
              return Flex(
                direction: c.maxWidth > c.maxHeight
                    ? Axis.horizontal
                    : Axis.vertical,
                children: [
                  Expanded(flex: 2, child: Center(child: picture)),
                  const SizedBox.square(dimension: 12),
                  Expanded(flex: 3, child: text),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

/// The word as far as it is built, always drawn as one text so the letters
/// really join.
class _JoiningWord extends StatelessWidget {
  const _JoiningWord({required this.session});

  final BuildWordSession session;

  @override
  Widget build(BuildContext context) {
    final word = session.word;
    final placed = session.placed;
    final color = session.isBuilt ? const Color(0xFF3E8E5E) : YakoColors.sea;
    final style = TextStyle(
      fontFamily: 'NotoNaskhArabic',
      fontSize: 120,
      height: 1.5,
      fontWeight: FontWeight.w700,
      color: color,
    );
    final Widget content;
    if (session.level.guided || session.isBuilt) {
      // Spans that differ only in colour are shaped together, so the pale
      // letters still join the ones in place.
      content = Text.rich(
        TextSpan(
          children: [
            TextSpan(text: word.parts.take(placed).join()),
            TextSpan(
              text: word.parts.skip(placed).join(),
              style: const TextStyle(color: Color(0xFFD5DCE0)),
            ),
          ],
        ),
        style: style,
        textDirection: TextDirection.rtl,
      );
    } else {
      content = Row(
        textDirection: TextDirection.rtl,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (placed > 0)
            Text(
              word.built(placed),
              style: style,
              textDirection: TextDirection.rtl,
            ),
          for (var i = placed; i < word.length; i++)
            Container(
              width: 84,
              height: 104,
              margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 38),
              decoration: BoxDecoration(
                color: i == placed
                    ? const Color(0xFFFFF4DC)
                    : const Color(0xFFF1F4F5),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: i == placed ? _gold : const Color(0xFFD5DCE0),
                  width: 4,
                ),
              ),
            ),
        ],
      );
    }
    if (placed == 0 || reduceMotionOf(context)) return content;
    // A little squeeze each time a letter joins.
    return TweenAnimationBuilder<double>(
      key: ValueKey('${session.round}.$placed'),
      tween: Tween(begin: 1.18, end: 1),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutBack,
      builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
      child: content,
    );
  }
}

class _Tray extends StatelessWidget {
  const _Tray({
    required this.session,
    required this.wobbles,
    required this.onTap,
  });

  final BuildWordSession session;
  final Map<int, int> wobbles;
  final void Function(LetterTile tile) onTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        const gap = 14.0;
        final n = session.tiles.length;
        // The biggest tiles that fit in one or two rows.
        double fit(int rows) {
          final columns = (n / rows).ceil();
          return min(
            (c.maxWidth - 24) / columns - gap,
            (c.maxHeight - 12) / rows - gap,
          );
        }

        final size = max(fit(1), fit(2)).clamp(48.0, 140.0);
        final hint = session.hint;
        return Center(
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final tile in session.tiles)
                _Tile(
                  key: ValueKey('tile${session.round}.${tile.id}'),
                  tile: tile,
                  size: size,
                  hinted: tile == hint,
                  wobbles: wobbles[tile.id] ?? 0,
                  onTap: () => onTap(tile),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    super.key,
    required this.tile,
    required this.size,
    required this.hinted,
    required this.wobbles,
    required this.onTap,
  });

  final LetterTile tile;
  final double size;
  final bool hinted;
  final int wobbles;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Its place stays empty, so the other letters don't jump around.
    if (tile.used) return SizedBox.square(dimension: size);
    final card = AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: hinted ? _gold : YakoColors.sea,
        borderRadius: BorderRadius.circular(size * 0.22),
        border: Border.all(color: Colors.white, width: hinted ? 7 : 5),
        boxShadow: const [BoxShadow(blurRadius: 6, color: Color(0x33000000))],
      ),
      child: Text(
        tile.label,
        textDirection: TextDirection.rtl,
        style: TextStyle(
          fontFamily: 'NotoNaskhArabic',
          fontSize: size * 0.56,
          height: 1.4,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
    return Draggable<LetterTile>(
      data: tile,
      feedback: Material(
        color: Colors.transparent,
        child: Transform.scale(scale: 1.1, child: card),
      ),
      childWhenDragging: Opacity(opacity: 0.3, child: card),
      child: Semantics(
        button: true,
        label: tile.letter,
        excludeSemantics: true,
        child: GestureDetector(
          onTap: onTap,
          child: AnswerFeedback(wrongs: wobbles, child: card),
        ),
      ),
    );
  }
}
