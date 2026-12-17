import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/voice.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../widgets/big_round_button.dart';
import '../../widgets/yako_image.dart';
import 'kind_choice.dart';
import 'surah_screens.dart' show noorGreen;

/// Placeholder pictures of the actions until the illustrator's art arrives.
const Map<String, IconData> kindPictures = {
  'share': Icons.toys_rounded,
  'keep': Icons.inventory_2_rounded,
  'help': Icons.volunteer_activism_rounded,
  'walk_away': Icons.directions_walk_rounded,
  'carry': Icons.shopping_bag_rounded,
  'play': Icons.sports_esports_rounded,
  'give': Icons.lunch_dining_rounded,
  'walk_past': Icons.directions_walk_rounded,
  'thanks': Icons.favorite_rounded,
  'grab': Icons.directions_run_rounded,
  'wash': Icons.clean_hands_rounded,
  'eat_dirty': Icons.restaurant_rounded,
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
  YakoPose _yako = YakoPose.curious;
  KindOption? _wobble;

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
      _yako = YakoPose.curious;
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
        _yako = YakoPose.jumping;
      case KindOutcome.thinkAgain:
        _say('$word? ${l10n.kindThinkAgain}', [clip, _ui('kindThinkAgain')]);
        _yako = YakoPose.thinking;
        _wobble = option;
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
      _yako = YakoPose.curious;
      _wobble = null;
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
                                icon:
                                    kindPictures[option.picture] ??
                                    Icons.help_rounded,
                                label: option.word(_lang),
                                highlighted:
                                    session.isSolved &&
                                    identical(option, session.current.kind),
                                wobble: identical(option, _wobble),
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
      return BigRoundButton(
        icon: Icons.arrow_forward_rounded,
        label: l10n.nextButton,
        color: noorGreen,
        onPressed: _next,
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
    required this.icon,
    required this.label,
    required this.highlighted,
    required this.wobble,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool highlighted;
  final bool wobble;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: wobble ? 1 : 0),
        duration: const Duration(milliseconds: 400),
        builder: (context, t, child) =>
            Transform.rotate(angle: sin(t * pi * 4) * 0.06, child: child),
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
                  Icon(icon, size: 110, color: noorGreen),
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
