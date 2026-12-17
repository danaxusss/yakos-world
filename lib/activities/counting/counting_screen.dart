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
import '../tap_choice/tap_choice_game.dart';
import '../tap_choice/tap_choice_session.dart';
import 'counting.dart';
import 'fish_pond.dart';

/// Count the fish: Yako asks "How many fish?" and the child pops the balloon
/// with that number. Uses the tap-choice template.
class CountingScreen extends StatefulWidget {
  const CountingScreen({super.key, this.random, this.rounds = 5});

  final Random? random;
  final int rounds;

  @override
  State<CountingScreen> createState() => _CountingScreenState();
}

class _CountingScreenState extends State<CountingScreen> {
  TapChoiceSession<NumberItem>? _session;
  late final TapChoiceGame<NumberItem> _game;
  String _sessionId = '';
  YakoPose _yako = YakoPose.curious;
  bool _busy = false;
  bool _celebrating = false;
  Timer? _next;

  AppServices get _services => AppServices.of(context);
  String get _lang => Localizations.localeOf(context).languageCode;
  int? get _profileId => _services.settings.activeProfile?.id;
  String get _difficultyKey => 'difficulty.counting.${_profileId ?? 0}';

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
        items: countingItems(band),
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

  String _ui(String key) => 'assets/audio/$_lang/ui/$key.mp3';

  void _ask() {
    final l10n = AppLocalizations.of(context);
    _say(l10n.countingInstruction, [_ui('countingInstruction')]);
  }

  void _onTap(NumberItem item) {
    final session = _session;
    if (session == null || _busy) return;
    final l10n = AppLocalizations.of(context);
    final target = session.current.target;
    switch (session.tap(item)) {
      case TapOutcome.correct:
        _busy = true;
        _game.celebrate(item);
        unawaited(
          _services.db.recordAttempt(
            profileId: _profileId,
            skillId: countingSkill(target),
            sessionId: _sessionId,
            correct: session.current.firstTry,
          ),
        );
        _say('${l10n.fishCount(target.value)} ${l10n.praiseGreat}', [
          'assets/audio/$_lang/counting/fish_${target.value}.mp3',
          _ui('praiseGreat'),
        ]);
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
      _say(l10n.celebration, [_ui('celebration')]);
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
                        child: FishPond(
                          key: ValueKey(session.roundIndex),
                          count: session.current.target.value,
                          seed: session.roundIndex,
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
