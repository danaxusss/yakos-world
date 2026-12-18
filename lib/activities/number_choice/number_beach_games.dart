import '../../l10n/generated/app_localizations.dart';
import '../counting/counting.dart';
import '../counting/fish_pond.dart';
import 'beach_scenes.dart';
import 'clock_face.dart';
import 'dirham_coins.dart';
import 'number_game.dart';
import '../../content/numerals.dart';

String _ui(String lang, String key) => 'assets/audio/$lang/ui/$key.mp3';
String _number(String lang, int n) => 'assets/audio/$lang/numbers/$n.mp3';

/// Count the fish: "How many fish?"
final NumberGame countingGame = NumberGame(
  id: 'counting',
  skillPrefix: 'count',
  range: countingRange,
  question: (l10n, _) => l10n.countingInstruction,
  questionClips: (lang, _) => [_ui(lang, 'countingInstruction')],
  answer: (l10n, r) => '${l10n.fishCount(r.target)} ${l10n.praiseGreat}',
  answerClips: (lang, r) => [
    'assets/audio/$lang/counting/fish_${r.target}.mp3',
    _ui(lang, 'praiseGreat'),
  ],
  scene: (context, r, _) => FishPond(count: r.target, seed: r.seed),
);

/// Add the shells: two groups of shells, "How many shells in all?"
final NumberGame addingGame = NumberGame(
  id: 'adding',
  skillPrefix: 'add',
  range: addingRange,
  question: (l10n, _) => l10n.addingInstruction,
  questionClips: (lang, _) => [_ui(lang, 'addingInstruction')],
  answer: (l10n, r) {
    final (a, b) = splitSum(r.target, r.seed);
    return l10n.sumAnswer(a, b, r.target);
  },
  answerClips: (lang, r) {
    final (a, b) = splitSum(r.target, r.seed);
    return ['assets/audio/$lang/adding/${a}_plus_$b.mp3'];
  },
  scene: (context, r, _) {
    final (a, b) = splitSum(r.target, r.seed);
    return ShellSum(a: a, b: b);
  },
);

/// Find the number: Yako says a number, the child pops it.
final NumberGame findNumberGame = NumberGame(
  id: 'find_number',
  skillPrefix: 'numeral',
  range: findNumberRange,
  question: (l10n, r) => l10n.findNumberInstruction(r.target),
  questionClips: (lang, r) => [
    _ui(lang, 'findNumberInstruction'),
    _number(lang, r.target),
  ],
  answer: (l10n, r) => '${NumberItem(r.target).glyph}! ${l10n.praiseGreat}',
  answerClips: (lang, r) => [_number(lang, r.target), _ui(lang, 'praiseGreat')],
  scene: (context, r, repeat) => ListenShell(
    label: AppLocalizations.of(context).repeatButton,
    onTap: repeat,
  ),
);

/// What comes next: "1 2 3 ?"
final NumberGame nextNumberGame = NumberGame(
  id: 'next_number',
  skillPrefix: 'sequence',
  range: nextNumberRange,
  question: (l10n, _) => l10n.nextNumberInstruction,
  questionClips: (lang, _) => [_ui(lang, 'nextNumberInstruction')],
  answer: (l10n, r) => '${NumberItem(r.target).glyph}! ${l10n.praiseGreat}',
  answerClips: (lang, r) => [_number(lang, r.target), _ui(lang, 'praiseGreat')],
  scene: (context, r, _) => NumberTrack(numbers: numbersBefore(r.target)),
);

/// Take away: shells on the sand, some roll away, "How many are left?"
final NumberGame subtractGame = NumberGame(
  id: 'subtract',
  skillPrefix: 'subtract',
  range: subtractRange,
  question: (l10n, _) => l10n.subtractInstruction,
  questionClips: (lang, _) => [_ui(lang, 'subtractInstruction')],
  answer: (l10n, r) {
    final (total, taken) = takeAway(r.target, r.seed);
    return l10n.differenceAnswer(total, taken, r.target);
  },
  answerClips: (lang, r) {
    final (total, taken) = takeAway(r.target, r.seed);
    return ['assets/audio/$lang/subtracting/${total}_minus_$taken.mp3'];
  },
  skillOf: (r) {
    final (total, taken) = takeAway(r.target, r.seed);
    return 'math.subtract.$total-$taken';
  },
  scene: (context, r, _) {
    final (total, taken) = takeAway(r.target, r.seed);
    return ShellTakeAway(total: total, taken: taken);
  },
);

String _clockClip(String lang, ClockTime t) =>
    'assets/audio/$lang/clock/${t.hour}_${t.isHalfPast ? '30' : '00'}.mp3';

/// What time is it? A big clock; the child pops the balloon with its time.
final NumberGame clockGame = NumberGame(
  id: 'clock',
  skillPrefix: 'clock',
  range: clockRange,
  itemOf: ClockTime.new,
  question: (l10n, _) => l10n.clockInstruction,
  questionClips: (lang, _) => [_ui(lang, 'clockInstruction')],
  answer: (l10n, r) {
    final t = ClockTime(r.target);
    return t.isHalfPast
        ? l10n.clockHalfPast(formatNumber(t.hour))
        : l10n.clockOClock(formatNumber(t.hour));
  },
  answerClips: (lang, r) => [_clockClip(lang, ClockTime(r.target))],
  itemClips: (lang, item) => [_clockClip(lang, item as ClockTime)],
  scene: (context, r, _) {
    final t = ClockTime(r.target);
    return ClockScene(hour: t.hour, minute: t.minute);
  },
);

/// Dirham shop: Moroccan coins on the counter, "How many dirhams?"
final NumberGame dirhamGame = NumberGame(
  id: 'dirham_shop',
  skillPrefix: 'money',
  range: dirhamRange,
  question: (l10n, _) => l10n.dirhamInstruction,
  questionClips: (lang, _) => [_ui(lang, 'dirhamInstruction')],
  answer: (l10n, r) => l10n.dirhamCount(r.target),
  answerClips: (lang, r) => ['assets/audio/$lang/dirhams/${r.target}.mp3'],
  scene: (context, r, _) => DirhamPile(coins: dirhamCoins(r.target, r.seed)),
);
