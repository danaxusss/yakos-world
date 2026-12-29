import 'dart:async';
import 'dart:math';

import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/sounds.dart';
import '../../audio/voice.dart';
import '../../characters/friends.dart';
import '../../content/letter_sounds_pack.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../learning/letter_sets.dart';
import '../../profiles/age_band.dart';
import '../../rewards/celebration.dart';
import '../../widgets/friend_game_bar.dart';
import 'letter_balloons.dart';
import 'letter_balloons_game.dart';
import '../../widgets/game_frame.dart';

/// "Letter balloons" in Letter Garden: balloons float up, each with a
/// letter. Kiki says a sound; the child pops every balloon with it. Uses the
/// letter sounds pack, its letter sets and its clips.
class LetterBalloonsScreen extends StatefulWidget {
  const LetterBalloonsScreen({super.key, this.random, this.rounds = 4});

  final Random? random;
  final int rounds;

  @override
  State<LetterBalloonsScreen> createState() => _LetterBalloonsScreenState();
}

class _LetterBalloonsScreenState extends State<LetterBalloonsScreen> {
  LetterSoundsPack? _pack;
  List<LetterItem> _letters = const [];
  LetterBalloonsSession? _session;
  LetterBalloonsGame? _game;
  String? _language;
  String _sessionId = '';
  FriendReaction _reaction = FriendReaction.hello;
  bool _celebrating = false;
  Timer? _next;

  AppServices get _services => AppServices.of(context);
  String get _lang => _language!;
  int? get _profileId => _services.settings.activeProfile?.id;
  AgeBand get _band => _services.settings.ageBand;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final language = Localizations.localeOf(context).languageCode;
    if (language == _language) return;
    _language = language;
    _load(language);
  }

  @override
  void dispose() {
    _next?.cancel();
    super.dispose();
  }

  Future<void> _load(String language) async {
    final pack = await LetterSoundsPack.load(language);
    if (!mounted) return;
    _pack = pack;
    await _newGame();
  }

  /// A new game, with the next letters to learn as in letter sounds.
  Future<void> _newGame() async {
    final letters = await nextLetters(
      _services.db,
      _pack!,
      game: 'letter_balloons',
      profileId: _profileId,
      random: widget.random,
    );
    if (!mounted) return;
    _letters = letters;
    _start();
  }

  void _start() {
    final session = LetterBalloonsSession(
      letters: _letters,
      band: _band,
      letterForms:
          _lang == 'ar' &&
          (_band == AgeBand.youngLearners || _band == AgeBand.brightStars),
      totalRounds: widget.rounds,
      random: widget.random,
    );
    setState(() {
      _sessionId = DateTime.now().microsecondsSinceEpoch.toString();
      _session = session;
      _celebrating = false;
      _reaction = _reaction.next(YakoMotion.wave);
      _game = LetterBalloonsGame(
        session: session,
        onBalloonTapped: _onTap,
        fontFamily: fontFamilyFor(Locale(_lang)),
        textDirection: Directionality.of(context),
        speed: balloonSpeedFor(_band),
        random: widget.random,
      );
    });
    _ask();
  }

  void _say(String text, List<String> clips) =>
      _services.voice.say(Utterance(text, clips: clips), language: _lang);

  String _ui(String key) => 'assets/audio/$_lang/ui/$key.mp3';

  void _ask() {
    final session = _session;
    if (session == null || _celebrating) return;
    final l10n = AppLocalizations.of(context);
    final target = session.target;
    _say(l10n.gamesABalloonsInstruction(target.sound), [
      _ui('gamesABalloonsInstruction'),
      _pack!.soundClip(target),
    ]);
  }

  void _react(YakoMotion motion) => _reaction = _reaction.next(motion);

  void _onTap(BalloonLetter balloon) {
    final session = _session;
    final game = _game;
    if (session == null || game == null || !mounted) return;
    final l10n = AppLocalizations.of(context);
    final pack = _pack!;
    final target = session.target;
    switch (session.tap(balloon)) {
      case BalloonOutcome.hit:
        _services.sounds.play(Sfx.correct);
        game.celebrate(balloon);
        _say(target.sound, [pack.soundClip(target)]);
        setState(() => _react(YakoMotion.giggle));
      case BalloonOutcome.roundComplete:
        _services.sounds.play(Sfx.star);
        game
          ..celebrate(balloon)
          ..holdSpawning = true;
        unawaited(
          _services.db.recordAttempt(
            profileId: _profileId,
            skillId: pack.skillId(target),
            sessionId: _sessionId,
            correct: session.firstTry,
          ),
        );
        final praise = [
          (l10n.praiseGreat, 'praiseGreat'),
          (l10n.praiseWellDone, 'praiseWellDone'),
          (l10n.praiseYouFoundIt, 'praiseYouFoundIt'),
        ][session.roundIndex % 3];
        _say('${praise.$1} ${l10n.letterSaysWord(target.sound, target.word)}', [
          _ui(praise.$2),
          pack.wordClip(target),
        ]);
        setState(() => _react(YakoMotion.celebrate));
        _next = Timer(const Duration(milliseconds: 2600), _advance);
      case BalloonOutcome.tryAgain:
        _services.sounds.play(Sfx.tryAgain);
        game.wobble(balloon);
        _say(l10n.tryAgainHint(target.sound), [
          _ui('tryAgainHint'),
          pack.soundClip(target),
        ]);
        setState(() => _react(YakoMotion.encourage));
      case BalloonOutcome.explored:
        _services.sounds.play(Sfx.tap);
        game.celebrate(balloon);
        _say(balloon.letter.sound, [pack.soundClip(balloon.letter)]);
        setState(() => _react(YakoMotion.giggle));
      case BalloonOutcome.ignored:
        break;
    }
  }

  void _advance() {
    if (!mounted) return;
    final session = _session!;
    final game = _game!..clearSky();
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
    game.holdSpawning = false;
    setState(() => _react(YakoMotion.idle));
    _ask();
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    final game = _game;
    return Scaffold(
      backgroundColor: const Color(0xFFCFE8F3),
      body: SafeArea(
        child: session == null || game == null
            ? const Center(child: CircularProgressIndicator())
            : GameFrame.friend(
                friendBar: FriendGameBar(
                  friend: Friend.kiki,
                  reaction: _reaction,
                  onRepeat: _celebrating ? null : _ask,
                ),
                children: [
                  if (_celebrating)
                    Expanded(child: PlayAgainButton(onPressed: _newGame))
                  else ...[
                    _RoundGoal(session: session, lang: _lang),
                    Expanded(
                      // Balloons fade away under the top bar, so they never
                      // cover the home button.
                      child: ClipRect(
                        child: ShaderMask(
                          blendMode: BlendMode.dstIn,
                          shaderCallback: (rect) => const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0x00FFFFFF),
                              Color(0xFFFFFFFF),
                              Color(0xFFFFFFFF),
                              Color(0x00FFFFFF),
                            ],
                            stops: [0, 0.12, 0.92, 1],
                          ).createShader(rect),
                          child: GameWidget(game: game),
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

/// The balloons still to pop this round. Under age 4 the letter is shown
/// too; older children find it by ear.
class _RoundGoal extends StatelessWidget {
  const _RoundGoal({required this.session, required this.lang});

  final LetterBalloonsSession session;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final showLetter =
        session.band == AgeBand.littleExplorers ||
        session.band == AgeBand.curiousMinds;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (showLetter)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 12),
            child: Text(
              session.target.glyph,
              style: TextStyle(
                fontFamily: fontFamilyFor(Locale(lang)),
                fontSize: 44,
                fontWeight: FontWeight.w700,
                color: YakoColors.sea,
              ),
            ),
          ),
        for (var i = 0; i < session.popsNeeded; i++)
          AnimatedScale(
            scale: i < session.popped ? 1.2 : 1,
            duration: const Duration(milliseconds: 250),
            child: Icon(
              Icons.circle,
              size: 28,
              color: i < session.popped
                  ? balloonDotColor
                  : const Color(0x553D3227),
            ),
          ),
      ],
    );
  }
}

/// Colour of a popped balloon in the round goal.
const Color balloonDotColor = Color(0xFFC8643B);
