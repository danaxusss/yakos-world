import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/app_services.dart';
import '../../app/theme.dart';
import '../../audio/sounds.dart';
import '../../profiles/age_band.dart';
import '../counting/counting.dart';
import '../../widgets/picture_art.dart';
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

const List<String> _carColors = ['red', 'blue', 'green', 'yellow', 'purple'];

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
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Flexible(child: _Engine()),
                          for (final (i, n) in numbers.indexed)
                            Flexible(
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
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: _engineRatio,
    child: Image.asset(
      picturePath('train', 'engine'),
      fit: BoxFit.fill,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    ),
  );
}

/// A wagon with its number on the cream sign. The missing one is white.
class _Carriage extends StatelessWidget {
  const _Carriage({required this.number, required this.color});

  final int? number;

  /// Colour name of the wagon picture.
  final String color;

  @override
  Widget build(BuildContext context) {
    final missing = number == null;
    return AspectRatio(
      aspectRatio: _wagonRatio,
      child: LayoutBuilder(
        builder: (context, box) => Stack(
          children: [
            Positioned.fill(
              child: Image.asset(
                picturePath('train', 'wagon_${missing ? 'white' : color}'),
                fit: BoxFit.fill,
                filterQuality: FilterQuality.medium,
                excludeFromSemantics: true,
              ),
            ),
            Positioned.fromRect(
              rect: Rect.fromLTRB(
                box.maxWidth * _sign.left,
                box.maxHeight * _sign.top,
                box.maxWidth * _sign.right,
                box.maxHeight * _sign.bottom,
              ),
              child: FittedBox(
                child: Text(
                  missing ? '?' : formatNumber(number!),
                  style: TextStyle(
                    fontFamily: 'Andika',
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                    color: missing ? YakoColors.terracotta : YakoColors.ink,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Width over height of the wagon pictures, and where their sign is.
const double _wagonRatio = 480 / 363;
const double _engineRatio = 480 / 428;
const Rect _sign = Rect.fromLTRB(0.2, 0.23, 0.8, 0.64);
