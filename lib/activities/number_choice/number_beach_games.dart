import '../../l10n/generated/app_localizations.dart';
import '../counting/counting.dart';
import '../counting/fish_pond.dart';
import 'beach_scenes.dart';
import 'number_game.dart';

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
