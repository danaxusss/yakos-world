import 'dart:async';
import 'dart:math';

import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/voice.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../learning/adaptive_difficulty.dart';
import '../../widgets/big_round_button.dart';
import '../../widgets/yako_image.dart';
import '../counting/counting.dart';
import '../tap_choice/tap_choice_game.dart';
import '../tap_choice/tap_choice_session.dart';
import 'number_game.dart';
import '../../rewards/celebration.dart';

/// Screen shared by every Number Beach number game: the round's picture on
/// top, number balloons below. See [NumberGame].
class NumberChoiceScreen extends StatefulWidget {
  const NumberChoiceScreen({
    super.key,
    required this.game,
    this.random,
    this.rounds = 5,
  });

  final NumberGame game;
  final Random? random;
  final int rounds;

  @override
  State<NumberChoiceScreen> createState() => _NumberChoiceScreenState();
}

class _NumberChoiceScreenState extends State<NumberChoiceScreen> {
  TapChoiceSession<NumberItem>? _session;
  late final TapChoiceGame<NumberItem> _game;
  late final int _seedBase = (widget.random ?? Random()).nextInt(1 << 20);
  String _sessionId = '';
  YakoPose _yako = YakoPose.curious;
  bool _busy = false;
  bool _celebrating = false;
  Timer? _next;

  NumberGame get _config => widget.game;
  AppServices get _services => AppServices.of(context);
  String get _lang => Localizations.localeOf(context).languageCode;
  int? get _profileId => _services.settings.activeProfile?.id;
  String get _difficultyKey => 'difficulty.${_config.id}.${_profileId ?? 0}';

  NumberRound get _round => NumberRound(
    target: _session!.current.target.value,
    seed: _seedBase + _session!.roundIndex,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_session != null) return;
    _game = TapChoiceGame<NumberItem>(
      onChoiceTapped: _onTap,
      fontFamily: 'Andika',
      // Numbers read left to right in every language, as in school.
      textDirection: TextDirection.ltr,
    );
    _services.db.readSetting(_difficultyKey).then((saved) {
      if (!mounted) return;
      final level = (int.tryParse(saved ?? '') ?? AdaptiveDifficulty.minLevel)
          .clamp(AdaptiveDifficulty.minLevel, AdaptiveDifficulty.maxLevel);
      _start(AdaptiveDifficulty(level: level));
    });
  }

  @override
  void dispose() {
    _next?.cancel();
    super.dispose();
  }

  void _start(AdaptiveDifficulty difficulty) {
    final band = _services.settings.ageBand;
    setState(() {
      _sessionId = DateTime.now().microsecondsSinceEpoch.toString();
      _session = TapChoiceSession<NumberItem>(
        items: _config.items(band),
        totalRounds: widget.rounds,
        difficulty: difficulty,
        errorless: band.errorless,
        random: widget.random,
      );
      _celebrating = false;
      _busy = false;
      _yako = YakoPose.curious;
    });
    _game.showChoices(_session!.current.choices);
    _ask();
  }

  void _say(String text, List<String> clips) =>
      _services.voice.say(Utterance(text, clips: clips), language: _lang);

  void _ask() {
    if (_session == null || _celebrating) return;
    final l10n = AppLocalizations.of(context);
    _say(_config.question(l10n, _round), _config.questionClips(_lang, _round));
  }

  void _onTap(NumberItem item) {
    final session = _session;
    if (session == null || _busy) return;
    final l10n = AppLocalizations.of(context);
    final round = _round;
    switch (session.tap(item)) {
      case TapOutcome.correct:
        _busy = true;
        _game.celebrate(item);
        unawaited(
          _services.db.recordAttempt(
            profileId: _profileId,
            skillId: _config.skill(round.target),
            sessionId: _sessionId,
            correct: session.current.firstTry,
          ),
        );
        _say(_config.answer(l10n, round), _config.answerClips(_lang, round));
        setState(() => _yako = YakoPose.laughing);
        _next = Timer(const Duration(milliseconds: 2400), _advance);
      case TapOutcome.tryAgain:
        _game.wobble(item);
        _ask();
        setState(() => _yako = YakoPose.thinking);
      case TapOutcome.explored:
        _game.celebrate(item);
        _say(item.glyph, ['assets/audio/$_lang/numbers/${item.value}.mp3']);
        setState(() => _yako = YakoPose.happy);
      case TapOutcome.ignored:
        break;
    }
  }

  void _advance() {
    if (!mounted) return;
    final session = _session!;
    unawaited(
      _services.db.writeSetting(_difficultyKey, '${session.difficulty.level}'),
    );
    if (session.isFinished) {
      final l10n = AppLocalizations.of(context);
      _say(l10n.celebration, ['assets/audio/$_lang/ui/celebration.mp3']);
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
    _game.showChoices(session.current.choices);
    _ask();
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
                          onPressed: () {
                            _services.voice.stop();
                            Navigator.of(context).pop();
                          },
                        ),
                        Expanded(
                          child: Center(child: YakoImage(_yako, height: 120)),
                        ),
                        if (!_celebrating)
                          BigRoundButton(
                            icon: Icons.volume_up_rounded,
                            label: l10n.repeatButton,
                            color: YakoColors.terracotta,
                            onPressed: _ask,
                          ),
                      ],
                    ),
                  ),
                  if (_celebrating)
                    Expanded(
                      child: Center(
                        child: BigRoundButton(
                          icon: Icons.replay_rounded,
                          label: l10n.playAgainButton,
                          size: 140,
                          onPressed: () => _start(session.difficulty),
                        ),
                      ),
                    )
                  else ...[
                    Expanded(
                      flex: 3,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: KeyedSubtree(
                          key: ValueKey(session.roundIndex),
                          child: _config.scene(context, _round, _ask),
                        ),
                      ),
                    ),
                    Expanded(flex: 3, child: GameWidget(game: _game)),
                  ],
                ],
              ),
      ),
    );
  }
}
