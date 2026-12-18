import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/voice.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../widgets/answer_feedback.dart';
import '../../widgets/big_round_button.dart';
import '../../widgets/picture_art.dart';
import '../../widgets/yako_image.dart';
import 'kind_choice.dart';
import 'surah_screens.dart' show noorGreen;
import '../../rewards/celebration.dart';

/// Pictures of the actions (tools/art/make_pictures.py).
final Map<String, String> kindPictures = {
  for (final name in [
    'share', 'keep', 'help', 'walk_away', 'carry', 'play', 'give', //
    'walk_past', 'thanks', 'grab', 'wash', 'eat_dirty',
  ])
    name: picturePath('noor/kind', name),
};

/// Good character: Yako tells a mini-story, the child chooses the kind
/// action, and Yako shows it.
class KindChoiceScreen extends StatefulWidget {
  const KindChoiceScreen({super.key, this.pack, this.random});

  final KindPack? pack;
  final Random? random;

  @override
  State<KindChoiceScreen> createState() => _KindChoiceScreenState();
}

class _KindChoiceScreenState extends State<KindChoiceScreen> {
  KindPack? _pack;
  KindSession? _session;
  YakoPose _yako = YakoPose.listening;
  final Map<KindOption, int> _wobbles = {};

  AppServices get _services => AppServices.of(context);
  String get _lang => Localizations.localeOf(context).languageCode;

  @override
  void initState() {
    super.initState();
    final pack = widget.pack;
    if (pack != null) {
      _pack = pack;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _start();
      });
    } else {
      KindPack.load().then((p) {
        if (!mounted) return;
        _pack = p;
        _start();
      });
    }
  }

  void _say(String text, List<String> clips) =>
      _services.voice.say(Utterance(text, clips: clips), language: _lang);

  String _ui(String key) => 'assets/audio/$_lang/ui/$key.mp3';

  void _start() {
    setState(() {
      _session = KindSession(
        scenarios: _pack!.scenarios,
        errorless: _services.settings.ageBand.errorless,
        random: widget.random,
      );
      _yako = YakoPose.listening;
    });
    _tellStory();
  }

  void _tellStory() {
    final story = _session!.current;
    _say(story.promptText(_lang), [_pack!.promptClip(_lang, story)]);
  }

  void _choose(KindOption option) {
    final session = _session!;
    final l10n = AppLocalizations.of(context);
    final story = session.current;
    final outcome = session.choose(option);
    final word = option.word(_lang);
    final clip = _pack!.optionClip(_lang, story, option);
    switch (outcome) {
      case KindOutcome.kind:
        final done = session.isFinished;
        _say('$word. ${l10n.kindPraise}${done ? ' ${l10n.celebration}' : ''}', [
          clip,
          _ui('kindPraise'),
          if (done) _ui('celebration'),
        ]);
        if (done) unawaited(celebrateFinish(context));
        _yako = YakoPose.jumping;
      case KindOutcome.thinkAgain:
        _say('$word? ${l10n.kindThinkAgain}', [clip, _ui('kindThinkAgain')]);
        _yako = YakoPose.thinking;
        _wobbles[option] = (_wobbles[option] ?? 0) + 1;
      case KindOutcome.shown:
        final kind = story.kind;
        _say('${kind.word(_lang)}. ${l10n.kindPraise}', [
          _pack!.optionClip(_lang, story, kind),
          _ui('kindPraise'),
        ]);
        _yako = YakoPose.happy;
      case KindOutcome.ignored:
        return;
    }
    setState(() {});
  }

  void _next() {
    setState(() {
      _session!.next();
      _yako = YakoPose.listening;
      _wobbles.clear();
    });
    _tellStory();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = _session;
    return Scaffold(
      backgroundColor: Color.lerp(YakoColors.sand, noorGreen, 0.1),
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
                          child: Center(
                            child: session.isSolved
                                // Yako doing the kind action.
                                ? Image.asset(
                                    session.current.yakoAsset,
                                    height: 150,
                                    excludeFromSemantics: true,
                                  )
                                : YakoImage(_yako, height: 150),
                          ),
                        ),
                        _actionButton(l10n, session),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(24),
                        onTap: _tellStory,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            session.current.promptText(_lang),
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 24),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 32,
                          runSpacing: 24,
                          children: [
                            for (final option in session.options)
                              _OptionCard(
                                picture: kindPictures[option.picture],
                                label: option.word(_lang),
                                highlighted:
                                    session.isSolved &&
                                    identical(option, session.current.kind),
                                wobbles: _wobbles[option] ?? 0,
                                onTap: () => _choose(option),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _actionButton(AppLocalizations l10n, KindSession s) {
    if (s.isFinished) {
      return BigRoundButton(
        icon: Icons.replay_rounded,
        label: l10n.playAgainButton,
        color: YakoColors.terracotta,
        onPressed: _start,
      );
    }
    if (s.isSolved) {
      // Toddlers have to find the way on by themselves: it breathes.
      return Pulse(
        active: _services.settings.ageBand.errorless,
        child: BigRoundButton(
          icon: Icons.arrow_forward_rounded,
          label: l10n.nextButton,
          color: noorGreen,
          onPressed: _next,
        ),
      );
    }
    return BigRoundButton(
      icon: Icons.volume_up_rounded,
      label: l10n.repeatButton,
      color: YakoColors.terracotta,
      onPressed: _tellStory,
    );
  }
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({
    required this.picture,
    required this.label,
    required this.highlighted,
    required this.wobbles,
    required this.onTap,
  });

  final String? picture;
  final String label;
  final bool highlighted;
  final int wobbles;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: AnswerFeedback(
        correct: highlighted,
        wrongs: wobbles,
        child: Material(
          color: highlighted ? const Color(0xFFDDF0E3) : Colors.white,
          borderRadius: BorderRadius.circular(28),
          elevation: highlighted ? 8 : 3,
          child: InkWell(
            borderRadius: BorderRadius.circular(28),
            onTap: onTap,
            child: Container(
              width: 220,
              constraints: const BoxConstraints(minHeight: 200),
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PictureArt(picture, size: 130, fallbackColor: noorGreen),
                  const SizedBox(height: 8),
                  ExcludeSemantics(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 18),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
