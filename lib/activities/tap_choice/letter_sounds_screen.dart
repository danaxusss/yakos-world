import 'dart:async';
import 'dart:math';

import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/voice.dart';
import '../../content/letter_sounds_pack.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../learning/adaptive_difficulty.dart';
import '../../widgets/big_round_button.dart';
import '../../widgets/yako_image.dart';
import 'tap_choice_game.dart';
import 'tap_choice_session.dart';
import '../../rewards/celebration.dart';

/// Spoken instruction for one round, built from the target's sound.
typedef SoundInstruction = String Function(AppLocalizations l10n, String sound);

String _letterSoundsInstruction(AppLocalizations l10n, String sound) =>
    l10n.letterSoundsInstruction(sound);

/// The letter sounds activity: Yako says a sound, the child pops the balloon
/// with that letter. Built on the reusable tap-choice template.
///
/// The same screen plays any "hear it, tap it" pack in
/// `assets/content/<activity>/`: harakat, syllables, words to blend...
class LetterSoundsScreen extends StatefulWidget {
  const LetterSoundsScreen({
    super.key,
    this.activity = 'letter_sounds',
    this.instruction = _letterSoundsInstruction,
    this.instructionKey = 'letterSoundsInstruction',
    this.random,
  });

  /// Content folder of the pack, e.g. `letter_sounds` or `harakat`.
  final String activity;

  /// What Yako says each round, and the ARB key of its voice clip.
  final SoundInstruction instruction;
  final String instructionKey;

  /// Seeded in tests so rounds are predictable.
  final Random? random;

  @override
  State<LetterSoundsScreen> createState() => _LetterSoundsScreenState();
}

class _LetterSoundsScreenState extends State<LetterSoundsScreen> {
  LetterSoundsPack? _pack;
  TapChoiceSession<LetterItem>? _session;
  TapChoiceGame<LetterItem>? _game;
  String? _language;
  String _sessionId = '';
  YakoPose _yako = YakoPose.curious;
  bool _busy = false;
  bool _celebrating = false;
  Timer? _nextRound;

  AppServices get _services => AppServices.of(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final language = Localizations.localeOf(context).languageCode;
    if (language != _language) {
      _language = language;
      _load(language);
    }
  }

  @override
  void dispose() {
    _nextRound?.cancel();
    super.dispose();
  }

  int? get _profileId => _services.settings.activeProfile?.id;

  String get _difficultyKey =>
      'difficulty.${widget.activity}.$_language.${_profileId ?? 0}';

  Future<void> _load(String language) async {
    final pack = await LetterSoundsPack.load(
      language,
      activity: widget.activity,
    );
    final letters = await _lettersToPlay(pack);
    final saved = int.tryParse(
      await _services.db.readSetting(_difficultyKey) ?? '',
    );
    if (!mounted) return;
    final level = (saved ?? AdaptiveDifficulty.minLevel).clamp(
      AdaptiveDifficulty.minLevel,
      AdaptiveDifficulty.maxLevel,
    );
    setState(() {
      _pack = pack;
      _game = TapChoiceGame<LetterItem>(
        onChoiceTapped: _onTap,
        fontFamily: fontFamilyFor(Locale(language)),
        textDirection: Directionality.of(context),
      );
      _startSession(letters, AdaptiveDifficulty(level: level));
    });
  }

  /// The letter set the child is learning now: sets unlock in order as their
  /// letters are mastered.
  Future<List<LetterItem>> _lettersToPlay(LetterSoundsPack pack) async {
    final mastered = <String>{};
    for (final item in pack.items) {
      final skill = pack.skillId(item);
      if (await _services.db.isSkillMastered(skill, profileId: _profileId)) {
        mastered.add(item.id);
      }
    }
    final review = Random().nextInt(pack.setCount);
    return pack.setItems(pack.currentSet(mastered, reviewIndex: review));
  }

  Future<void> _playAgain(AdaptiveDifficulty difficulty) async {
    final letters = await _lettersToPlay(_pack!);
    if (!mounted) return;
    setState(() => _startSession(letters, difficulty));
  }

  void _startSession(List<LetterItem> letters, AdaptiveDifficulty difficulty) {
    final pack = _pack!;
    _sessionId = DateTime.now().microsecondsSinceEpoch.toString();
    _session = TapChoiceSession<LetterItem>(
      items: letters,
      totalRounds: pack.rounds,
      difficulty: difficulty,
      errorless: _services.settings.ageBand.errorless,
      random: widget.random,
    );
    _celebrating = false;
    _busy = false;
    _yako = YakoPose.curious;
    _game!.showChoices(_session!.current.choices);
    _sayInstruction();
  }

  void _say(Utterance utterance) =>
      _services.voice.say(utterance, language: _language!);

  String _ui(String key) => 'assets/audio/$_language/ui/$key.mp3';

  void _sayInstruction() {
    final l10n = AppLocalizations.of(context);
    final target = _session!.current.target;
    _say(
      Utterance(
        widget.instruction(l10n, target.sound),
        clips: [_ui(widget.instructionKey), _pack!.soundClip(target)],
      ),
    );
  }

  void _onTap(LetterItem item) {
    final session = _session;
    if (session == null || _busy) return;
    final l10n = AppLocalizations.of(context);
    final target = session.current.target;
    switch (session.tap(item)) {
      case TapOutcome.correct:
        _busy = true;
        _game!.celebrate(item);
        final firstTry = session.current.firstTry;
        unawaited(
          _services.db.recordAttempt(
            profileId: _profileId,
            skillId: _pack!.skillId(target),
            sessionId: _sessionId,
            correct: firstTry,
          ),
        );
        final praise = [
          (l10n.praiseGreat, 'praiseGreat'),
          (l10n.praiseWellDone, 'praiseWellDone'),
          (l10n.praiseYouFoundIt, 'praiseYouFoundIt'),
        ][session.roundIndex % 3];
        _say(
          Utterance(
            '${praise.$1} ${l10n.letterSaysWord(target.sound, target.word)}',
            clips: [_ui(praise.$2), _pack!.wordClip(target)],
          ),
        );
        setState(() => _yako = YakoPose.laughing);
        _nextRound = Timer(const Duration(milliseconds: 2400), _advance);
      case TapOutcome.tryAgain:
        _game!.wobble(item);
        _say(
          Utterance(
            l10n.tryAgainHint(target.sound),
            clips: [_ui('tryAgainHint'), _pack!.soundClip(target)],
          ),
        );
        setState(() => _yako = YakoPose.thinking);
      case TapOutcome.explored:
        _game!.celebrate(item);
        _say(
          Utterance(
            l10n.letterSaysWord(item.sound, item.word),
            clips: [_pack!.soundClip(item), _pack!.wordClip(item)],
          ),
        );
        setState(() => _yako = YakoPose.happy);
      case TapOutcome.ignored:
        break;
    }
  }

  void _advance() {
    if (!mounted) return;
    final session = _session!;
    unawaited(
      _services.db.writeSetting(
        _difficultyKey,
        session.difficulty.level.toString(),
      ),
    );
    if (session.isFinished) {
      final l10n = AppLocalizations.of(context);
      _say(Utterance(l10n.celebration, clips: [_ui('celebration')]));
      unawaited(celebrateFinish(context));
      setState(() {
        _celebrating = true;
        _yako = YakoPose.jumping;
      });
      return;
    }
    session.next();
    setState(() {
      _busy = false;
      _yako = YakoPose.curious;
    });
    _game!.showChoices(session.current.choices);
    _sayInstruction();
  }

  void _goHome() {
    _services.voice.stop();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = _session;
    return Scaffold(
      body: SafeArea(
        child: session == null
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        BigRoundButton(
                          icon: Icons.home_rounded,
                          label: l10n.homeButton,
                          color: YakoColors.olive,
                          onPressed: _goHome,
                        ),
                        Expanded(
                          child: Center(child: YakoImage(_yako, height: 150)),
                        ),
                        if (!_celebrating)
                          BigRoundButton(
                            icon: Icons.volume_up_rounded,
                            label: l10n.repeatButton,
                            color: YakoColors.terracotta,
                            onPressed: _sayInstruction,
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: _celebrating
                        ? Center(
                            child: BigRoundButton(
                              icon: Icons.replay_rounded,
                              label: l10n.playAgainButton,
                              size: 140,
                              onPressed: () => _playAgain(session.difficulty),
                            ),
                          )
                        : GameWidget(game: _game!),
                  ),
                  _Stars(
                    total: session.totalRounds,
                    earned: session.finishedRounds.length,
                  ),
                ],
              ),
      ),
    );
  }
}

/// One star per round. Every finished round earns a star: no failure state.
class _Stars extends StatelessWidget {
  const _Stars({required this.total, required this.earned});

  final int total;
  final int earned;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < total; i++)
            AnimatedScale(
              scale: i < earned ? 1.2 : 1,
              duration: const Duration(milliseconds: 300),
              child: Icon(
                i < earned ? Icons.star_rounded : Icons.star_outline_rounded,
                size: 44,
                color: const Color(0xFFD9A441),
              ),
            ),
        ],
      ),
    );
  }
}
