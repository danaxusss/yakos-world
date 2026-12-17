import 'dart:async';
import 'dart:math';

import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/voice.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../widgets/big_round_button.dart';
import '../../widgets/yako_image.dart';
import '../tap_choice/tap_choice_game.dart';
import '../tap_choice/tap_choice_session.dart';
import 'animal_sounds_pack.dart';
import '../../rewards/celebration.dart';

/// Animal sounds on Discovery Zoo: Yako makes an animal's sound, the child
/// pops the balloon with that animal. Built on the tap-choice template.
class AnimalSoundsScreen extends StatefulWidget {
  const AnimalSoundsScreen({super.key, this.random});

  final Random? random;

  @override
  State<AnimalSoundsScreen> createState() => _AnimalSoundsScreenState();
}

class _AnimalSoundsScreenState extends State<AnimalSoundsScreen> {
  AnimalSoundsPack? _pack;
  TapChoiceSession<AnimalItem>? _session;
  TapChoiceGame<AnimalItem>? _game;
  YakoPose _yako = YakoPose.listening;
  bool _busy = false;
  bool _celebrating = false;
  Timer? _nextRound;

  AppServices get _services => AppServices.of(context);
  String get _lang => Localizations.localeOf(context).languageCode;

  @override
  void initState() {
    super.initState();
    AnimalSoundsPack.load().then((pack) {
      if (!mounted) return;
      setState(() {
        _pack = pack;
        _game = TapChoiceGame<AnimalItem>(
          onChoiceTapped: _onTap,
          fontFamily: fontFamilyFor(Locale(_lang)),
          textDirection: Directionality.of(context),
        );
        _start();
      });
    });
  }

  @override
  void dispose() {
    _nextRound?.cancel();
    super.dispose();
  }

  void _say(Utterance utterance) =>
      _services.voice.say(utterance, language: _lang);

  String _ui(String key) => 'assets/audio/$_lang/ui/$key.mp3';

  void _start() {
    _session = TapChoiceSession<AnimalItem>(
      items: _pack!.items,
      totalRounds: _pack!.rounds,
      errorless: _services.settings.ageBand.errorless,
      random: widget.random,
    );
    _celebrating = false;
    _busy = false;
    _yako = YakoPose.listening;
    _game!.showChoices(_session!.current.choices);
    _sayInstruction();
  }

  void _sayInstruction() {
    final l10n = AppLocalizations.of(context);
    final target = _session!.current.target;
    _say(
      Utterance(
        l10n.zooInstruction(target.sound(_lang)),
        clips: [_ui('zooInstruction'), _pack!.soundClip(target)],
      ),
    );
  }

  void _onTap(AnimalItem item) {
    final session = _session;
    if (session == null || _busy) return;
    final l10n = AppLocalizations.of(context);
    final pack = _pack!;
    final target = session.current.target;
    switch (session.tap(item)) {
      case TapOutcome.correct:
        _busy = true;
        _game!.celebrate(item);
        _say(
          Utterance(
            '${item.word(_lang)}! ${l10n.praiseGreat}',
            clips: [pack.wordClip(_lang, item), _ui('praiseGreat')],
          ),
        );
        setState(() => _yako = YakoPose.laughing);
        _nextRound = Timer(const Duration(milliseconds: 2400), _advance);
      case TapOutcome.tryAgain:
        _game!.wobble(item);
        _say(
          Utterance(
            l10n.tryAgainHint(target.sound(_lang)),
            clips: [_ui('tryAgainHint'), pack.soundClip(target)],
          ),
        );
        setState(() => _yako = YakoPose.thinking);
      case TapOutcome.explored:
        _game!.wobble(item);
        _say(
          Utterance(
            '${item.word(_lang)}: ${item.sound(_lang)}',
            clips: [pack.wordClip(_lang, item), pack.soundClip(item)],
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
      _yako = YakoPose.listening;
    });
    _game!.showChoices(session.current.choices);
    _sayInstruction();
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
                              onPressed: () => setState(_start),
                            ),
                          )
                        : GameWidget(game: _game!),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < session.totalRounds; i++)
                          Icon(
                            i < session.finishedRounds.length
                                ? Icons.pets_rounded
                                : Icons.pets_outlined,
                            size: 44,
                            color: const Color(0xFF4E9A8A),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
