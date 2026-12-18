import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/sounds.dart';
import '../../profiles/age_band.dart';
import '../counting/counting.dart';
import 'number_game.dart';
import '../../content/numerals.dart';

/// Biggest number on the train: number clips go up to 20.
const int trainMax = 20;

/// Missing numbers per age band. Toddlers fill the last carriage of 1 2 _.
({int min, int max}) numberTrainRange(AgeBand band) => switch (band) {
  AgeBand.littleExplorers => (min: 2, max: 3),
  AgeBand.curiousMinds => (min: 1, max: 5),
  AgeBand.youngLearners => (min: 1, max: 10),
  AgeBand.brightStars => (min: 2, max: trainMax),
};

/// The carriages of a round: numbers in order with one gap (`null`) where
/// [target] goes. Toddlers count from 1 with the gap last; older children
/// get the gap anywhere, and ages 6–8 sometimes count in twos. Stable per
/// [seed]. Numbers stay between 0 and [trainMax].
List<int?> trainNumbers(int target, int seed, AgeBand band) {
  final random = Random(seed);
  if (band == AgeBand.littleExplorers) {
    // 1 2 _ : the next number, counting from one.
    return [for (var n = 1; n < target; n++) n, null];
  }
  final length = switch (band) {
    AgeBand.littleExplorers => 3,
    AgeBand.curiousMinds || AgeBand.youngLearners => 4,
    AgeBand.brightStars => 5,
  };
  List<int> gaps(int step) => [
    for (var i = 0; i < length; i++)
      if (target - i * step >= (step == 1 ? 1 : 0) &&
          target + (length - 1 - i) * step <= trainMax)
        i,
  ];
  var step = 1;
  if (band == AgeBand.brightStars && random.nextBool() && gaps(2).isNotEmpty) {
    step = 2;
  }
  final options = gaps(step);
  final gap = options[random.nextInt(options.length)];
  final first = target - gap * step;
  return [for (var i = 0; i < length; i++) i == gap ? null : first + i * step];
}

String _ui(String lang, String key) => 'assets/audio/$lang/ui/$key.mp3';

/// Number Beach: a train rolls in with one carriage number missing.
final NumberGame numberTrainGame = NumberGame(
  id: 'number_train',
  skillPrefix: 'train',
  range: numberTrainRange,
  question: (l10n, _) => l10n.gamesANumberTrainInstruction,
  questionClips: (lang, _) => [_ui(lang, 'gamesANumberTrainInstruction')],
  answer: (l10n, r) => '${NumberItem(r.target).glyph}! ${l10n.praiseGreat}',
  answerClips: (lang, r) => [
    'assets/audio/$lang/numbers/${r.target}.mp3',
    _ui(lang, 'praiseGreat'),
  ],
  scene: (context, r, repeat) => NumberTrain(
    numbers: trainNumbers(
      r.target,
      r.seed,
      AppServices.of(context).settings.ageBand,
    ),
    onTap: repeat,
  ),
);

const List<Color> _carColors = [
  Color(0xFFC8643B),
  Color(0xFF2B7A9B),
  Color(0xFF7A8B3C),
  Color(0xFFD9A441),
  Color(0xFF6B5CA5),
];

/// A train of numbered carriages that rolls in from the start of the line.
/// Numbers read left to right in every language, as in school. Tapping the
/// train toots and says the question again.
class NumberTrain extends StatelessWidget {
  const NumberTrain({super.key, required this.numbers, this.onTap});

  final List<int?> numbers;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFCFE8F3), Color(0xFFF6E7C8)],
            ),
          ),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              AppServices.maybeOf(context)?.sounds.play(Sfx.whoosh);
              onTap?.call();
            },
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: -1, end: 0),
              duration: const Duration(milliseconds: 1200),
              curve: Curves.easeOutBack,
              builder: (context, t, child) => FractionalTranslation(
                translation: Offset(t, 0),
                child: child,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                child: Column(
                  children: [
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Expanded(child: _Engine()),
                          for (final (i, n) in numbers.indexed)
                            Expanded(
                              child: _Carriage(
                                number: n,
                                color: _carColors[i % _carColors.length],
                              ),
                            ),
                        ],
                      ),
                    ),
                    Container(height: 8, color: YakoColors.ink),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Engine extends StatelessWidget {
  const _Engine();

  @override
  Widget build(BuildContext context) =>
      const CustomPaint(painter: _EnginePainter(), child: SizedBox.expand());
}

class _EnginePainter extends CustomPainter {
  const _EnginePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = min(size.width, size.height * 1.1);
    final left = size.width - w;
    final bottom = size.height;
    final body = Paint()..color = const Color(0xFFD64541);
    final dark = Paint()..color = YakoColors.ink;
    // Cab and boiler.
    canvas.drawRRect(
      RRect.fromLTRBR(
        left + w * 0.05,
        bottom - w * 0.85,
        left + w * 0.5,
        bottom - w * 0.2,
        Radius.circular(w * 0.06),
      ),
      body,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(
        left + w * 0.45,
        bottom - w * 0.55,
        left + w * 0.98,
        bottom - w * 0.2,
        Radius.circular(w * 0.1),
      ),
      body,
    );
    // Window and chimney.
    canvas.drawRRect(
      RRect.fromLTRBR(
        left + w * 0.14,
        bottom - w * 0.75,
        left + w * 0.4,
        bottom - w * 0.55,
        Radius.circular(w * 0.04),
      ),
      Paint()..color = const Color(0xFFCFE8F3),
    );
    canvas.drawRect(
      Rect.fromLTRB(
        left + w * 0.72,
        bottom - w * 0.78,
        left + w * 0.84,
        bottom - w * 0.55,
      ),
      dark,
    );
    for (final x in [0.25, 0.75]) {
      canvas.drawCircle(
        Offset(left + w * x, bottom - w * 0.12),
        w * 0.12,
        dark,
      );
    }
  }

  @override
  bool shouldRepaint(_EnginePainter old) => false;
}

class _Carriage extends StatelessWidget {
  const _Carriage({required this.number, required this.color});

  final int? number;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final missing = number == null;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: AspectRatio(
        aspectRatio: 0.9,
        // Stretch: the carriage is as wide as its slot, whatever the number.
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: missing ? const Color(0x33FFFFFF) : color,
                  borderRadius: BorderRadius.circular(16),
                  border: missing
                      ? Border.all(color: YakoColors.terracotta, width: 4)
                      : null,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: FittedBox(
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text(
                          missing ? '?' : formatNumber(number!),
                          style: TextStyle(
                            fontFamily: 'Andika',
                            fontWeight: FontWeight.w700,
                            color: missing
                                ? YakoColors.terracotta
                                : YakoColors.ink,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 20,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  for (var i = 0; i < 2; i++)
                    Container(
                      width: 18,
                      height: 18,
                      decoration: const BoxDecoration(
                        color: YakoColors.ink,
                        shape: BoxShape.circle,
                      ),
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
