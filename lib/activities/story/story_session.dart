import 'dart:math';

import '../../profiles/age_band.dart';
import 'story_pack.dart';

/// Stories are gentler for ages 2–4: two pictures to choose from, fewer
/// things to count, and never "think again".
bool storyIsLittle(AgeBand band) =>
    band == AgeBand.littleExplorers || band == AgeBand.curiousMinds;

enum StoryChoiceOutcome {
  /// The kind (or fine) choice: praise, and the characters show it.
  kind,

  /// Ages 4+: another choice. A gentle "which is kinder?"; choose again.
  thinkAgain,

  /// Ages 2–4: another choice. The kind one is shown instead; never a
  /// failure.
  shown,

  /// The page's choice is already made.
  ignored,
}

/// What the child has done on one page.
class _PageState {
  _PageState(this.options);

  final List<StoryOption> options;
  final Map<int, bool> reacting = {};
  final Map<String, String> chosenPictures = {};
  final Set<int> counted = {};
  StoryOption? chosen;
  int wrongChoices = 0;
  bool done = false;
}

/// Game logic of the story template: page by page, each page done once its
/// interaction is (a tap, a choice, or counting).
class StorySession {
  StorySession(this.story, {this.little = false, Random? random})
    : _random = random ?? Random() {
    _pages = [for (final page in story.pages) _PageState(_optionsFor(page))];
  }

  final Story story;

  /// Ages 2–4 (see [storyIsLittle]).
  final bool little;
  final Random _random;
  late final List<_PageState> _pages;
  int _index = 0;

  List<StoryOption> _optionsFor(StoryPage page) {
    final all = page.interaction.options;
    if (all.isEmpty) return const [];
    List<StoryOption> picked = [...all];
    if (little && all.length > 2) {
      final kind = all.firstWhere((o) => o.kind);
      final other = all.firstWhere((o) => !identical(o, kind));
      picked = [kind, other];
    }
    return picked..shuffle(_random);
  }

  int get index => _index;
  int get pageCount => story.pages.length;
  StoryPage get page => story.pages[_index];
  _PageState get _state => _pages[_index];

  bool get isFirstPage => _index == 0;
  bool get isLastPage => _index == story.pages.length - 1;
  bool get pageDone => _state.done;
  bool get isFinished => isLastPage && pageDone;

  /// The pictures to choose from on this page (none on other pages).
  List<StoryOption> get options => _state.options;
  StoryOption? get chosen => _state.chosen;
  int get wrongChoices => _state.wrongChoices;

  /// The objects to count on this page.
  List<StoryPicture> get countObjects {
    final interaction = page.interaction;
    if (interaction.type != StoryInteractionType.count) return const [];
    final n = little
        ? (interaction.little ?? interaction.objects.length)
        : null;
    return n == null
        ? interaction.objects
        : interaction.objects.take(n).toList();
  }

  Set<int> get counted => Set.unmodifiable(_state.counted);

  /// The picture character [i] shows now: after a choice, the chosen
  /// picture; when tapped, their reaction.
  String pictureOf(int i) {
    final character = page.characters[i];
    final base = _state.chosenPictures[character.who] ?? character.picture;
    return (_state.reacting[i] ?? false) ? character.tap : base;
  }

  bool isReacting(int i) => _state.reacting[i] ?? false;

  /// Taps character [i]: they switch between their picture and their
  /// reaction. Finishes a tap page.
  void tapCharacter(int i) {
    RangeError.checkValidIndex(i, page.characters);
    _state.reacting[i] = !isReacting(i);
    if (page.interaction.type == StoryInteractionType.tap) _state.done = true;
  }

  StoryChoiceOutcome choose(StoryOption option) {
    final state = _state;
    if (state.chosen != null) return StoryChoiceOutcome.ignored;
    if (option.kind) {
      _apply(option);
      return StoryChoiceOutcome.kind;
    }
    state.wrongChoices++;
    if (little) {
      _apply(state.options.firstWhere((o) => o.kind));
      return StoryChoiceOutcome.shown;
    }
    return StoryChoiceOutcome.thinkAgain;
  }

  void _apply(StoryOption option) {
    final state = _state;
    state
      ..chosen = option
      ..done = true
      ..reacting.clear()
      ..chosenPictures.addAll(option.then);
  }

  /// Counts object [i]. Returns how many are counted now, or null if it was
  /// already counted.
  int? countTap(int i) {
    RangeError.checkValidIndex(i, countObjects);
    final state = _state;
    if (!state.counted.add(i)) return null;
    if (state.counted.length == countObjects.length) state.done = true;
    return state.counted.length;
  }

  /// Turns to the next page once this one is done. Returns whether it did.
  bool next() {
    if (!pageDone || isLastPage) return false;
    _index++;
    return true;
  }

  /// Turns back a page (always allowed). Returns whether it did.
  bool back() {
    if (isFirstPage) return false;
    _index--;
    return true;
  }
}
