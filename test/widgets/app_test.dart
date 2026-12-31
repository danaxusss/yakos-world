import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/activities/counting/fish_pond.dart';
import 'package:yakos_world/activities/drag_match/letter_match_screen.dart';
import 'package:yakos_world/activities/memory/memory_screen.dart';
import 'package:yakos_world/activities/number_choice/beach_scenes.dart';
import 'package:yakos_world/activities/number_choice/number_choice_screen.dart';
import 'package:yakos_world/activities/picture_choice/picture_choice_screen.dart';
import 'package:yakos_world/activities/tracing/tracing_screen.dart';
import 'package:yakos_world/activities/tap_choice/letter_sounds_screen.dart';
import 'package:yakos_world/app/app_services.dart';
import 'package:yakos_world/app/yakos_app.dart';
import 'package:yakos_world/audio/voice.dart';
import 'package:yakos_world/characters/cast.dart';
import 'package:yakos_world/data/app_database.dart';
import 'package:yakos_world/l10n/generated/app_localizations.dart';
import 'package:yakos_world/parent/dashboard_screen.dart';
import 'package:yakos_world/parent/parent_challenge_dialog.dart';
import 'package:yakos_world/parent/sleep_screen.dart';
import 'package:yakos_world/profiles/age_band.dart';
import 'package:yakos_world/profiles/avatars.dart';
import 'package:yakos_world/screens/profile_editor_screen.dart';
import 'package:yakos_world/screens/welcome_screen.dart';
import 'package:yakos_world/screens/hero_picker_screen.dart';
import 'package:yakos_world/screens/home_screen.dart';
import 'package:yakos_world/screens/parent_area_screen.dart';
import 'package:yakos_world/widgets/big_round_button.dart';
import 'package:yakos_world/world/island_screen.dart';
import 'package:yakos_world/world/world.dart';
import 'package:yakos_world/world/world_map.dart';

Future<(AppDatabase, RecordingVoice, AppSettings)> pumpApp(
  WidgetTester tester, {
  String language = 'en',
  List<(String, AgeBand)> children = const [('Yaakoub', AgeBand.curiousMinds)],
  Size size = const Size(1280, 800),
}) async {
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  final voice = RecordingVoice();
  for (final (name, band) in children) {
    await db.addProfile(name: name, ageBand: band.name);
  }
  final settings = AppSettings(
    db,
    locale: Locale(language),
    profiles: await db.allProfiles(),
    heroes: {for (final p in await db.allProfiles()) p.id: GameCharacter.yako},
  );
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    AppServices(
      db: db,
      voice: voice,
      settings: settings,
      child: YakosApp(settings: settings),
    ),
  );
  await tester.pumpAndSettle();
  return (db, voice, settings);
}

/// Answers the parent gate's maths question correctly.
Future<void> solveParentChallenge(WidgetTester tester) async {
  final dialog = tester.widget<ParentChallengeDialog>(
    find.byType(ParentChallengeDialog),
  );
  await tester.tap(find.text('${dialog.challenge.answer}'));
  await tester.pumpAndSettle();
}

void main() {
  for (final (language, direction) in [
    ('en', TextDirection.ltr),
    ('ar', TextDirection.rtl),
    ('fr', TextDirection.ltr),
  ]) {
    testWidgets('home screen in $language is $direction', (tester) async {
      await pumpApp(tester, language: language);
      expect(find.byType(HomeScreen), findsOneWidget);
      final context = tester.element(find.byType(HomeScreen));
      expect(Directionality.of(context), direction);
    });
  }

  testWidgets('a new child first chooses who to be', (tester) async {
    final (_, voice, settings) = await pumpApp(tester);
    await settings.addProfile(name: 'Lina', ageBand: AgeBand.curiousMinds);
    await tester.pumpAndSettle();
    expect(find.byType(HeroPickerScreen), findsOneWidget);
    expect(voice.said.last, 'Who do you want to be?');
    await tester.tap(find.bySemanticsLabel('Fati'));
    await tester.pumpAndSettle();
    expect(voice.said.last, 'Fati');
    await tester.tap(find.bySemanticsLabel('Play with Fati'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(settings.cast.hero, GameCharacter.fati);
    await tester.tap(find.bySemanticsLabel("Hello! I'm Fati. Let's play!"));
    expect(voice.said.last, "Hello! I'm Fati. Let's play!");

    // And can change their mind.
    await tester.tap(find.bySemanticsLabel('Change my character'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Yako'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Play with Yako'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(settings.cast, Cast.standard);
  });

  testWidgets('tapping Yako speaks the greeting', (tester) async {
    final (_, voice, _) = await pumpApp(tester);
    await tester.tap(find.bySemanticsLabel("Hello! I'm Yako. Let's play!"));
    expect(voice.said, ["Hello! I'm Yako. Let's play!"]);
  });

  testWidgets('a short tap does not open the parent area', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byIcon(Icons.lock_outline_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(ParentAreaScreen), findsNothing);
  });

  testWidgets('holding 3 s opens the parent area; language switches to RTL', (
    tester,
  ) async {
    final (db, _, settings) = await pumpApp(tester);
    final gesture = await tester.startGesture(
      tester.getCenter(find.byIcon(Icons.lock_outline_rounded)),
    );
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    await gesture.up();
    expect(find.byType(ParentAreaScreen), findsNothing);
    await solveParentChallenge(tester);
    expect(find.byType(ParentAreaScreen), findsOneWidget);

    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();
    expect(settings.locale, const Locale('ar'));
    expect(await db.readSetting(AppSettings.localeKey), 'ar');
    final context = tester.element(find.byType(ParentAreaScreen));
    expect(Directionality.of(context), TextDirection.rtl);
  });

  testWidgets('a wrong answer keeps the parent area closed', (tester) async {
    await pumpApp(tester);
    final gesture = await tester.startGesture(
      tester.getCenter(find.byIcon(Icons.lock_outline_rounded)),
    );
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    await gesture.up();
    final dialog = tester.widget<ParentChallengeDialog>(
      find.byType(ParentChallengeDialog),
    );
    expect(find.textContaining(' plus '), findsOneWidget);
    final wrong = dialog.challenge.choices.firstWhere(
      (c) => c != dialog.challenge.answer,
    );
    await tester.tap(find.text('$wrong'));
    await tester.pumpAndSettle();
    expect(find.byType(ParentChallengeDialog), findsNothing);
    expect(find.byType(ParentAreaScreen), findsNothing);
  });

  testWidgets('turning Noor Garden off hides its island', (tester) async {
    final (_, _, settings) = await pumpApp(tester);
    expect(find.bySemanticsLabel('Noor Garden'), findsOneWidget);
    await settings.parent.setNoorGarden(false);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Noor Garden'), findsNothing);
  });

  testWidgets('the parent area shows the play settings', (tester) async {
    await pumpApp(tester);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(
      MaterialPageRoute<void>(builder: (_) => const ParentAreaScreen()),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('High contrast'), 200);
    expect(find.text('Daily play time'), findsOneWidget);
    expect(find.text('Voice and sounds'), findsOneWidget);
    expect(find.text('Games for every age'), findsOneWidget);
  });

  testWidgets('Yako goes to sleep when the daily time is up', (tester) async {
    final (db, voice, settings) = await pumpApp(tester);
    await settings.parent.setDailyLimit(10);
    await tester.pump(const Duration(minutes: 9, seconds: 50));
    expect(find.byType(SleepScreen), findsNothing);
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(find.byType(SleepScreen), findsOneWidget);
    expect(voice.said.last, startsWith('Yako is sleepy.'));
    final today = AppDatabase.dayKey(DateTime.now());
    final id = settings.activeProfile!.id;
    expect((await db.playDay(id, today))!.seconds, 600);

    // A parent unlocks 10 more minutes.
    final gesture = await tester.startGesture(
      tester.getCenter(
        find.descendant(
          of: find.byType(SleepScreen),
          matching: find.byIcon(Icons.lock_outline_rounded),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    await gesture.up();
    await solveParentChallenge(tester);
    expect(find.byType(SleepScreen), findsNothing);
    expect((await db.playDay(id, today))!.extraSeconds, 600);
  });

  testWidgets('the dashboard shows each child\'s time and skills', (
    tester,
  ) async {
    final (db, _, settings) = await pumpApp(
      tester,
      children: const [
        ('Yaakoub', AgeBand.curiousMinds),
        ('Sara', AgeBand.youngLearners),
      ],
    );
    final id = settings.profiles.first.id;
    await db.addPlaySeconds(id, AppDatabase.dayKey(DateTime.now()), 600);
    for (final session in ['a', 'b', 'c']) {
      await db.recordAttempt(
        profileId: id,
        skillId: 'en.letter_sound.s',
        sessionId: session,
        correct: true,
      );
    }
    final navigator = tester.state<NavigatorState>(
      find.byType(Navigator).first,
    );
    navigator.push(
      MaterialPageRoute<void>(builder: (_) => const DashboardScreen()),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ChildProgressCard), findsNWidgets(2));
    expect(find.text('Today: 10 min · This week: 10 min'), findsOneWidget);
    expect(find.text('Mastered (1)'), findsOneWidget);
    expect(find.text('Letter sound (EN): s'), findsOneWidget);
  });

  testWidgets('high contrast turns the background white', (tester) async {
    final (_, _, settings) = await pumpApp(tester);
    ThemeData theme() => Theme.of(tester.element(find.byType(HomeScreen)));
    expect(theme().scaffoldBackgroundColor, isNot(Colors.white));
    await settings.parent.setHighContrast(true);
    await tester.pumpAndSettle();
    expect(theme().scaffoldBackgroundColor, Colors.white);
  });

  testWidgets('letter sounds speaks the instruction with big buttons', (
    tester,
  ) async {
    final (_, voice, _) = await pumpApp(tester);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => LetterSoundsScreen(random: Random(1)),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 500));

    expect(voice.said.single, startsWith('Find the letter that says '));
    for (final button in tester.widgetList<BigRoundButton>(
      find.byType(BigRoundButton),
    )) {
      expect(button.size, greaterThanOrEqualTo(minTouchTarget));
    }

    await tester.tap(find.byIcon(Icons.volume_up_rounded));
    expect(voice.said.length, 2);

    await tester.tap(find.byIcon(Icons.home_rounded));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(LetterSoundsScreen), findsNothing);
  });

  testWidgets('first launch: welcome, add a child, then home', (tester) async {
    final (db, _, settings) = await pumpApp(tester, children: const []);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);

    await tester.ensureVisible(find.text('Add a child'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add a child'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileEditorScreen), findsOneWidget);

    await tester.enterText(find.byType(TextField), '  Yaakoub ');
    await tester.tap(find.text('2–3 years: Little Explorers'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.byType(HeroPickerScreen), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Play with Yako'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(settings.activeProfile?.name, 'Yaakoub');
    expect(settings.ageBand, AgeBand.littleExplorers);
    expect((await db.allProfiles()).single.name, 'Yaakoub');
  });

  testWidgets('with two children, the player can be switched by picture', (
    tester,
  ) async {
    final (_, voice, settings) = await pumpApp(
      tester,
      children: const [
        ('Yaakoub', AgeBand.littleExplorers),
        ('Sara', AgeBand.youngLearners),
      ],
    );
    expect(settings.activeProfile?.name, 'Yaakoub');
    await tester.tap(find.bySemanticsLabel('Who is playing?'));
    await tester.pumpAndSettle();
    expect(voice.said.last, 'Who is playing?');
    expect(find.byType(AvatarCircle), findsNWidgets(3));

    await tester.tap(find.text('Sara'));
    await tester.pumpAndSettle();
    expect(settings.activeProfile?.name, 'Sara');
    expect(settings.ageBand, AgeBand.youngLearners);
  });

  testWidgets('one child: no player switcher on home', (tester) async {
    await pumpApp(tester);
    expect(find.byType(AvatarCircle), findsNothing);
  });

  testWidgets('the map shows every island at a toddler-safe size', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.byType(WorldMap), findsOneWidget);
    final buttons = tester.widgetList<IslandButton>(find.byType(IslandButton));
    expect(buttons.length, worldIslands.length);
    for (final b in buttons) {
      expect(b.size, greaterThanOrEqualTo(minTouchTarget));
    }
  });

  group('phone held sideways (844 x 390)', () {
    const phone = Size(844, 390);
    bool onScreen(Rect r) =>
        r.left >= 0 && r.top >= 0 && r.right <= 844 && r.bottom <= 390;

    testWidgets('welcome: the language choice and "Add a child" are visible', (
      tester,
    ) async {
      await pumpApp(tester, children: const [], size: phone);
      expect(find.byType(WelcomeScreen), findsOneWidget);
      expect(onScreen(tester.getRect(find.text('Add a child'))), isTrue);
      expect(onScreen(tester.getRect(find.text('Français'))), isTrue);
    });

    testWidgets('home: islands fit the sea without overlapping', (
      tester,
    ) async {
      await pumpApp(tester, size: phone);
      final rects = [
        for (final e in find.byType(IslandButton).evaluate())
          tester.getRect(find.byWidget(e.widget)),
      ];
      final sea = tester.getRect(find.byType(WorldMap));
      for (final (i, a) in rects.indexed) {
        expect(a.bottom, lessThanOrEqualTo(sea.bottom + 0.5));
        expect(a.width, greaterThanOrEqualTo(WorldMap.minIslandSize));
        for (final b in rects.skip(i + 1)) {
          expect(a.overlaps(b), isFalse, reason: '$a overlaps $b');
        }
      }
    });

    testWidgets('island: the first tiles are fully on screen', (tester) async {
      await pumpApp(tester, size: phone);
      await tester.tap(find.bySemanticsLabel('Alphabet Meadow'));
      await tester.pumpAndSettle();
      final tiles = find.byType(ActivityTile);
      expect(onScreen(tester.getRect(tiles.at(0))), isTrue);
      expect(onScreen(tester.getRect(tiles.at(1))), isTrue);
      expect(
        tester.getSize(tiles.at(0)).height,
        greaterThanOrEqualTo(ActivityTile.minSize),
      );
    });
  });

  testWidgets('a sleeping island says "coming soon" and stays on the map', (
    tester,
  ) async {
    final sleeping = worldIslands.where((i) => !i.isOpen);
    if (sleeping.isEmpty) return; // Every island has activities.
    final en = lookupAppLocalizations(const Locale('en'));
    final (_, voice, _) = await pumpApp(tester);
    await tester.ensureVisible(find.bySemanticsLabel(sleeping.first.name(en)));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(sleeping.first.name(en)));
    await tester.pumpAndSettle();
    expect(voice.said.last, 'This island is still growing. Come back soon!');
    expect(find.byType(IslandScreen), findsNothing);
  });

  testWidgets('the letters island opens and starts letter sounds', (
    tester,
  ) async {
    final (_, voice, _) = await pumpApp(tester);
    await tester.tap(find.bySemanticsLabel('Alphabet Meadow'));
    await tester.pumpAndSettle();
    expect(voice.said.last, 'Alphabet Meadow');
    expect(find.byType(IslandScreen), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Letter sounds'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(LetterSoundsScreen), findsOneWidget);
    expect(voice.said, contains('Letter sounds'));
  });

  testWidgets('a toddler sees only toddler games unless a parent shows all', (
    tester,
  ) async {
    final (_, _, settings) = await pumpApp(
      tester,
      children: const [('Yaakoub', AgeBand.littleExplorers)],
    );
    await tester.tap(find.bySemanticsLabel('Alphabet Meadow'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Letter sounds'), findsOneWidget);
    expect(find.bySemanticsLabel('Trace the letters'), findsNothing);
    await tester.tap(find.byIcon(Icons.home_rounded));
    await tester.pumpAndSettle();

    await settings.parent.setAllGames(true);
    await tester.tap(find.bySemanticsLabel('Alphabet Meadow'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Trace the letters'), findsOneWidget);
  });

  testWidgets('harakat is on the letters island in Arabic only', (
    tester,
  ) async {
    final (_, voice, _) = await pumpApp(tester, language: 'ar');
    await tester.tap(find.bySemanticsLabel('حديقة الحروف'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('الحركات'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(LetterSoundsScreen), findsOneWidget);
    expect(voice.said.last, startsWith('أين '));
    await tester.tap(find.byIcon(Icons.home_rounded));
    await tester.pumpAndSettle();
  });

  testWidgets('harakat is hidden in English', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.bySemanticsLabel('Alphabet Meadow'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Short vowels'), findsNothing);
    expect(find.bySemanticsLabel('Letter sounds'), findsOneWidget);
  });

  testWidgets('the map runs right to left in Arabic', (tester) async {
    await pumpApp(tester, language: 'ar');
    final first = tester.getCenter(find.bySemanticsLabel('حديقة الحروف'));
    final second = tester.getCenter(find.bySemanticsLabel('شاطئ الأرقام'));
    expect(first.dx, greaterThan(second.dx));
  });

  testWidgets('memory match on Logic Forest: a toddler board of 4 cards', (
    tester,
  ) async {
    final (_, voice, _) = await pumpApp(
      tester,
      children: const [('Yaakoub', AgeBand.littleExplorers)],
    );
    await tester.tap(find.bySemanticsLabel('Logic Forest'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Memory match'));
    await tester.pumpAndSettle();
    expect(find.byType(MemoryScreen), findsOneWidget);
    expect(voice.said.last, 'Find two cards that are the same.');
    final cards = find.byType(MemoryCardView);
    expect(cards, findsNWidgets(4));
    expect(tester.getSize(cards.first).width, greaterThan(minTouchTarget));

    await tester.tap(cards.first);
    await tester.pumpAndSettle();
    expect(voice.said.last, isNotEmpty);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('count the fish on Number Beach asks how many', (tester) async {
    final (_, voice, _) = await pumpApp(tester);
    await tester.tap(find.bySemanticsLabel('Number Beach'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Count the fish'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(NumberChoiceScreen), findsOneWidget);
    expect(voice.said.last, 'How many fish?');
    final fish = find.byType(Fish).evaluate().length;
    expect(fish, inInclusiveRange(1, 5));
  });

  for (final (title, question, scene) in [
    ('Add the shells', 'How many shells in all?', ShellSum),
    ('What comes next?', 'Which number comes next?', NumberTrack),
  ]) {
    testWidgets('$title on Number Beach asks its question', (tester) async {
      final (_, voice, _) = await pumpApp(tester);
      await tester.tap(find.bySemanticsLabel('Number Beach'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel(title));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 600));
      expect(voice.said.last, question);
      expect(find.byType(scene), findsOneWidget);
    });
  }

  testWidgets('find the number says the number in Arabic', (tester) async {
    final (_, voice, _) = await pumpApp(tester, language: 'ar');
    await tester.tap(find.bySemanticsLabel('شاطئ الأرقام'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('اِبْحَثْ عَنِ العَدَد'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(voice.said.last, matches(RegExp(r'^أَيْنَ العَدَد [1-5]؟$')));
    final said = voice.said.length;
    await tester.tap(find.byType(ListenShell));
    await tester.pump();
    expect(voice.said.length, said + 1);
  });

  Future<void> openLetterMatch(WidgetTester tester) async {
    await tester.tap(find.bySemanticsLabel('Alphabet Meadow'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Big and small letters'));
    await tester.pumpAndSettle();
    expect(find.byType(LetterMatchScreen), findsOneWidget);
  }

  testWidgets('letter match: toddlers tap and each letter goes home', (
    tester,
  ) async {
    final (_, voice, _) = await pumpApp(
      tester,
      children: const [('Yaakoub', AgeBand.littleExplorers)],
    );
    await openLetterMatch(tester);
    expect(voice.said.last, 'Tap a letter to send it home.');
    final capitals = RegExp(r'^[A-Z]$');
    final letters = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .where(capitals.hasMatch)
        .toList();
    expect(letters.length, 2);
    for (final l in letters) {
      await tester.tap(find.text(l));
      await tester.pumpAndSettle();
    }
    expect(voice.said.last, endsWith('Hooray! You did it!'));
  });

  testWidgets('letter match: drag a capital onto its small letter', (
    tester,
  ) async {
    final (_, voice, _) = await pumpApp(tester);
    await openLetterMatch(tester);
    expect(voice.said.last, 'Drag each big letter to its small letter.');
    final capital = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .firstWhere(RegExp(r'^[A-Z]$').hasMatch);
    final small = capital.toLowerCase();
    final gesture = await tester.startGesture(
      tester.getCenter(find.text(capital)),
    );
    await tester.pump();
    await gesture.moveTo(tester.getCenter(find.text(small)));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(voice.said.last, '$small! Well done!');
    expect(find.text(capital), findsNothing);
  });

  for (final (title, question) in [
    ('Patterns', 'Which one comes next?'),
    ('Odd one out', 'Which one is different?'),
    ('Big and small', 'Tap the biggest one.'),
  ]) {
    testWidgets('$title in Logic Forest asks and reacts', (tester) async {
      final (_, voice, _) = await pumpApp(tester);
      await tester.tap(find.bySemanticsLabel('Logic Forest'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.bySemanticsLabel(title));
      await tester.tap(find.bySemanticsLabel(title));
      await tester.pumpAndSettle();
      expect(find.byType(PictureChoiceScreen), findsOneWidget);
      expect(voice.said.last, question);
      final cards = find.byType(ChoiceCard);
      expect(cards, findsAtLeastNWidgets(2));
      expect(
        tester.getSize(cards.first).shortestSide,
        greaterThan(minTouchTarget),
      );
      final said = voice.said.length;
      await tester.tap(cards.first);
      await tester.pump();
      expect(voice.said.length, said + 1, reason: 'every tap gets feedback');
      await tester.pump(const Duration(seconds: 3));
    });
  }

  testWidgets('patterns lay out right to left in Arabic', (tester) async {
    await pumpApp(tester, language: 'ar');
    await tester.tap(find.bySemanticsLabel('غابة الألغاز'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.bySemanticsLabel('الأَنْماط'));
    await tester.tap(find.bySemanticsLabel('الأَنْماط'));
    await tester.pumpAndSettle();
    final gap = tester.getCenter(find.text('?'));
    expect(gap.dx, lessThan(640), reason: 'the gap ends the row on the left');
  });

  testWidgets('more or fewer on Number Beach shows two groups', (tester) async {
    final (_, voice, _) = await pumpApp(tester);
    await tester.tap(find.bySemanticsLabel('Number Beach'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.bySemanticsLabel('More or fewer'));
    await tester.tap(find.bySemanticsLabel('More or fewer'));
    await tester.pumpAndSettle();
    expect(voice.said.last, 'Which has more starfish?');
    expect(find.byType(ChoiceCard), findsNWidgets(2));
  });

  testWidgets('trace the numbers: dragging along "1" moves to the next', (
    tester,
  ) async {
    final (_, voice, _) = await pumpApp(tester);
    await tester.tap(find.bySemanticsLabel('Number Beach'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Trace the numbers'));
    // The bead pulses forever, so pump for a while instead of settling.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(TracingScreen), findsOneWidget);
    expect(voice.said.last, 'Follow the dots with your finger.');

    final pad = find.byType(TracingPad);
    final box = tester.getRect(pad);
    Offset at(double x, double y) =>
        Offset(box.left + x * box.width, box.top + y * box.height);
    Future<void> trace(List<List<double>> pts) async {
      final g = await tester.startGesture(at(pts.first[0], pts.first[1]));
      for (final p in pts.skip(1)) {
        await g.moveTo(at(p[0], p[1]));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await g.up();
      await tester.pump();
    }

    // The flag, the stem, then the foot.
    await trace([
      for (var i = 0; i <= 8; i++) [0.33 + 0.17 * i / 8, 0.25 - 0.15 * i / 8],
    ]);
    await trace([
      for (var i = 0; i <= 24; i++) [0.5, 0.1 + 0.8 * i / 24],
    ]);
    await trace([
      for (var i = 0; i <= 12; i++) [0.32 + 0.36 * i / 12, 0.852],
    ]);
    expect(voice.said.last, '1! Great job!');
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('shapes hunt on Number Beach asks for a shape', (tester) async {
    final (_, voice, _) = await pumpApp(tester);
    await tester.tap(find.bySemanticsLabel('Number Beach'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.bySemanticsLabel('Shapes hunt'));
    await tester.tap(find.bySemanticsLabel('Shapes hunt'));
    await tester.pumpAndSettle();
    expect(
      voice.said.last,
      matches(RegExp(r'^Find the (circle|square|triangle|star|heart)\.$')),
    );
    expect(find.byType(ChoiceCard), findsAtLeastNWidgets(2));
  });

  testWidgets('shapes hunt names the shape a toddler taps', (tester) async {
    final (_, voice, _) = await pumpApp(
      tester,
      children: const [('Yaakoub', AgeBand.littleExplorers)],
    );
    await tester.tap(find.bySemanticsLabel('Number Beach'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.bySemanticsLabel('Shapes hunt'));
    await tester.tap(find.bySemanticsLabel('Shapes hunt'));
    await tester.pumpAndSettle();
    final asked = RegExp(r'Find the (\w+)\.').firstMatch(voice.said.last)!;
    const names = ['Circle', 'Square', 'Triangle', 'Star', 'Heart'];
    for (final card in find.byType(ChoiceCard).evaluate().toList()) {
      await tester.tap(find.byWidget(card.widget));
      await tester.pump();
      final said = voice.said.last;
      if (names.contains(said)) {
        expect(said.toLowerCase(), isNot(asked.group(1)));
      }
    }
    await tester.pump(const Duration(seconds: 3));
  });
}
