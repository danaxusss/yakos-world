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
import '../tap_choice/tap_choice_session.dart';
import 'dua_pack.dart';
import 'surah_screens.dart' show noorGreen;
import '../../rewards/celebration.dart';

/// Scenes of Yako's day (tools/art/make_pictures.py).
final Map<String, String> duaScenes = {
  for (final name in ['eating', 'sleeping', 'waking', 'leaving_home'])
    name: picturePath('noor/dua', name),
};

/// Daily du'a: Yako says a du'a, the child taps the moment of the day when we
/// say it. Reuses the tap-choice session, with scenes instead of balloons.
class DuaScreen extends StatefulWidget {
  const DuaScreen({super.key, this.pack, this.random});

  final DuaPack? pack;
  final Random? random;

  @override
  State<DuaScreen> createState() => _DuaScreenState();
}

class _DuaScreenState extends State<DuaScreen> {
  static const int rounds = 4;

  DuaPack? _pack;
  TapChoiceSession<DuaItem>? _session;
  YakoPose _yako = YakoPose.listening;
  String? _explored;

  /// Goes up on each "try again", per scene, to wobble its card.
  final Map<String, int> _wobbles = {};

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
      DuaPack.load().then((p) {
        if (!mounted) return;
        _pack = p;
        _start();
      });
    }
  }

  void _start() {
    final band = _services.settings.ageBand;
    setState(() {
      _session = TapChoiceSession<DuaItem>(
        items: _pack!.items,
        totalRounds: rounds,
        errorless: band.errorless,
        random: widget.random,
      );
      _yako = YakoPose.listening;
      _explored = null;
      _wobbles.clear();
    });
    final l10n = AppLocalizations.of(context);
    _services.voice.say(
      Utterance(
        l10n.noorDuaInstruction,
        clips: ['assets/audio/$_lang/ui/noorDuaInstruction.mp3'],
      ),
      language: _lang,
    );
  }

  /// The du'a itself, always in Arabic.
  void _sayDua() {
    final item = _session!.current.target;
    _services.voice.say(
      Utterance(item.arabic, clips: [_pack!.duaClip(item)]),
      language: 'ar',
    );
  }

  void _tap(DuaItem item) {
    final session = _session!;
    final l10n = AppLocalizations.of(context);
    final outcome = session.tap(item);
    switch (outcome) {
      case TapOutcome.correct:
        final done = session.isFinished;
        _services.voice.say(
          Utterance(
            done
                ? '${item.sceneText(_lang)} ${l10n.celebration}'
                : item.sceneText(_lang),
            clips: [
              _pack!.sceneClip(_lang, item),
              if (done) 'assets/audio/$_lang/ui/celebration.mp3',
            ],
          ),
          language: _lang,
        );
        _yako = done ? YakoPose.jumping : YakoPose.happy;
        if (done) unawaited(celebrateFinish(context));
        _explored = null;
      case TapOutcome.tryAgain:
        _yako = YakoPose.thinking;
        _wobbles[item.id] = (_wobbles[item.id] ?? 0) + 1;
        _sayDua();
      case TapOutcome.explored:
        // Toddler mode: the tapped scene tells its own du'a.
        _explored = item.id;
        _services.voice.say(
          Utterance(
            item.sceneText(_lang),
            clips: [_pack!.sceneClip(_lang, item)],
          ),
          language: _lang,
        );
      case TapOutcome.ignored:
        return;
    }
    setState(() {});
  }

  void _next() {
    setState(() {
      _session!.next();
      _yako = YakoPose.listening;
      _explored = null;
      _wobbles.clear();
    });
    _sayDua();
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
                          child: Center(child: YakoImage(_yako, height: 130)),
                        ),
                        _actionButton(l10n, session),
                      ],
                    ),
                  ),
                  // The du'a, with tashkeel, in a calm card.
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(24),
                        onTap: _sayDua,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            session.current.target.arabic,
                            textAlign: TextAlign.center,
                            textDirection: TextDirection.rtl,
                            style: const TextStyle(
                              fontFamily: 'NotoNaskhArabic',
                              fontSize: 30,
                              height: 1.8,
                              color: noorGreen,
                            ),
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
                          spacing: 20,
                          runSpacing: 20,
                          children: [
                            for (final item in session.current.choices)
                              _SceneCard(
                                picture: duaScenes[item.picture],
                                label: item.sceneText(_lang),
                                highlighted:
                                    (session.isSolved &&
                                        item.id == session.current.target.id) ||
                                    _explored == item.id,
                                right:
                                    session.isSolved &&
                                    item.id == session.current.target.id,
                                wobbles: _wobbles[item.id] ?? 0,
                                onTap: () => _tap(item),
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

  Widget _actionButton(AppLocalizations l10n, TapChoiceSession<DuaItem> s) {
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
      onPressed: _sayDua,
    );
  }
}

class _SceneCard extends StatelessWidget {
  const _SceneCard({
    required this.picture,
    required this.label,
    required this.highlighted,
    required this.onTap,
    this.right = false,
    this.wobbles = 0,
  });

  final String? picture;
  final String label;
  final bool highlighted;
  final bool right;
  final int wobbles;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: AnswerFeedback(
        correct: right,
        wrongs: wobbles,
        child: Material(
          color: highlighted ? const Color(0xFFDDF0E3) : Colors.white,
          borderRadius: BorderRadius.circular(28),
          elevation: highlighted ? 8 : 3,
          child: InkWell(
            borderRadius: BorderRadius.circular(28),
            onTap: onTap,
            child: SizedBox.square(
              dimension: 160,
              child: PictureArt(picture, size: 120, fallbackColor: noorGreen),
            ),
          ),
        ),
      ),
    );
  }
}
