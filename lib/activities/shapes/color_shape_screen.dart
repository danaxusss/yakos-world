import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/voice.dart';
import '../../content/colors_pack.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../profiles/age_band.dart';
import '../../widgets/big_round_button.dart';
import '../../widgets/yako_image.dart';
import '../tap_choice/tap_choice_session.dart' show TapOutcome;
import 'color_shape_session.dart';
import 'shape_painter.dart';
import 'shapes_pack.dart';
import '../../rewards/celebration.dart';

/// Choices on the board per age band.
int shapeChoicesFor(AgeBand band) => switch (band) {
  AgeBand.littleExplorers => 2,
  AgeBand.curiousMinds => 3,
  AgeBand.youngLearners => 4,
  AgeBand.brightStars => 5,
};

/// Find the colour (ages 2–6): "Where is red?". Each round shows one shape in
/// several colours. Shapes have their own game (shapes hunt on Number Beach),
/// so this one only asks for colours; the session can ask for shapes too.
class ColorShapeScreen extends StatefulWidget {
  const ColorShapeScreen({super.key, this.random});

  final Random? random;

  @override
  State<ColorShapeScreen> createState() => _ColorShapeScreenState();
}

class _ColorShapeScreenState extends State<ColorShapeScreen> {
  ColorsPack? _colors;
  ShapesPack? _shapes;
  ColorShapeSession? _session;
  YakoPose _yako = YakoPose.curious;
  String? _popped;
  String? _wobbling;
  Timer? _timer;

  AppServices get _services => AppServices.of(context);
  String get _lang => Localizations.localeOf(context).languageCode;

  @override
  void initState() {
    super.initState();
    Future.wait([ColorsPack.load(), ShapesPack.load()]).then((packs) {
      if (!mounted) return;
      _colors = packs[0] as ColorsPack;
      _shapes = packs[1] as ShapesPack;
      _start();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _say(Utterance utterance) =>
      _services.voice.say(utterance, language: _lang);

  String _ui(String key) => 'assets/audio/$_lang/ui/$key.mp3';

  void _start() {
    final band = _services.settings.ageBand;
    setState(() {
      _session = ColorShapeSession(
        // Black is hard to tell apart on small screens; keep it for drawing.
        colors: _colors!.items.where((c) => c.id != 'black').toList(),
        shapes: _shapes!.items,
        choiceCount: shapeChoicesFor(band),
        errorless: band.errorless,
        modes: const [QuizMode.color],
        random: widget.random,
      );
      _yako = YakoPose.curious;
      _popped = null;
    });
    _sayQuestion();
  }

  /// The word for the round's answer: a colour or a shape.
  (String, String) _answer(ColorShape c, QuizMode mode) => switch (mode) {
    QuizMode.color => (c.color.word(_lang), _colors!.wordClip(_lang, c.color)),
    QuizMode.shape => (c.shape.word(_lang), _shapes!.wordClip(_lang, c.shape)),
  };

  void _sayQuestion() {
    final l10n = AppLocalizations.of(context);
    final round = _session!.current;
    final target = round.target;
    final (thing, clip) = switch (round.mode) {
      QuizMode.color => (target.color.the(_lang), 'colors/${target.color.id}'),
      QuizMode.shape => (target.shape.the(_lang), 'shapes/${target.shape.id}'),
    };
    _say(
      Utterance(
        l10n.whereIs(thing),
        clips: [_ui('whereIs'), 'assets/audio/$_lang/${clip}_the.mp3'],
      ),
    );
  }

  void _tap(ColorShape choice) {
    final session = _session!;
    final l10n = AppLocalizations.of(context);
    final mode = session.current.mode;
    final (word, clip) = _answer(choice, mode);
    switch (session.tap(choice)) {
      case TapOutcome.correct:
        setState(() {
          _popped = choice.id;
          _yako = session.isFinished ? YakoPose.jumping : YakoPose.laughing;
        });
        if (session.isFinished) {
          _say(
            Utterance(
              '$word! ${l10n.celebration}',
              clips: [clip, _ui('celebration')],
            ),
          );
          unawaited(celebrateFinish(context));
          return;
        }
        _say(
          Utterance(
            '$word! ${l10n.praiseGreat}',
            clips: [clip, _ui('praiseGreat')],
          ),
        );
        _timer = Timer(const Duration(milliseconds: 2000), () {
          if (!mounted) return;
          session.next();
          setState(() {
            _popped = null;
            _yako = YakoPose.curious;
          });
          _sayQuestion();
        });
      case TapOutcome.tryAgain:
        _wobble(choice);
        setState(() => _yako = YakoPose.thinking);
        _sayQuestion();
      case TapOutcome.explored:
        // Toddlers: every tap names what they touched.
        _wobble(choice);
        setState(() => _yako = YakoPose.happy);
        _say(Utterance(word, clips: [clip]));
      case TapOutcome.ignored:
        break;
    }
  }

  void _wobble(ColorShape choice) {
    setState(() => _wobbling = choice.id);
    Timer(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _wobbling = null);
    });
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
                        BigRoundButton(
                          icon: session.isFinished
                              ? Icons.replay_rounded
                              : Icons.volume_up_rounded,
                          label: session.isFinished
                              ? l10n.playAgainButton
                              : l10n.repeatButton,
                          color: YakoColors.terracotta,
                          onPressed: session.isFinished ? _start : _sayQuestion,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 32,
                        runSpacing: 24,
                        children: [
                          for (final choice in session.current.choices)
                            _ShapeTile(
                              key: ValueKey(choice.id),
                              choice: choice,
                              label:
                                  '${choice.color.word(_lang)} '
                                  '${choice.shape.word(_lang)}',
                              popped: _popped == choice.id,
                              wobbling: _wobbling == choice.id,
                              onTap: () => _tap(choice),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < session.totalRounds; i++)
                          Icon(
                            i < session.finishedRounds
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            size: 44,
                            color: const Color(0xFFD9A441),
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

class _ShapeTile extends StatelessWidget {
  const _ShapeTile({
    super.key,
    required this.choice,
    required this.label,
    required this.popped,
    required this.wobbling,
    required this.onTap,
  });

  final ColorShape choice;
  final String label;
  final bool popped;
  final bool wobbling;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => onTap(),
        child: AnimatedRotation(
          turns: wobbling ? 0.03 : 0,
          duration: const Duration(milliseconds: 120),
          child: AnimatedScale(
            scale: popped ? 1.25 : 1,
            duration: const Duration(milliseconds: 250),
            curve: Curves.elasticOut,
            child: SizedBox.square(
              dimension: 170,
              child: CustomPaint(
                painter: ShapePainter(choice.shape.kind, choice.color.color),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
