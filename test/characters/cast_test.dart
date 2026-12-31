import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/activities/story/story_pack.dart';
import 'package:yakos_world/activities/story/story_strings.dart';
import 'package:yakos_world/app/app_services.dart';
import 'package:yakos_world/audio/cast_voice.dart';
import 'package:yakos_world/audio/voice.dart';
import 'package:yakos_world/characters/cast.dart';
import 'package:yakos_world/characters/cast_scope.dart';
import 'package:yakos_world/characters/cast_text.dart';
import 'package:yakos_world/characters/painted_scenes.dart';
import 'package:yakos_world/data/app_database.dart';
import 'package:yakos_world/profiles/age_band.dart';

String owner(String asset) {
  final file = asset.split('/').last;
  final folder = asset.split('/')[2];
  return folder == 'friends' ? file.split('_').first : folder;
}

class _ClipVoice extends RecordingVoice {
  final List<String> clips = [];
  @override
  Future<void> say(Utterance u, {required String language}) async =>
      clips.addAll(u.clips);
}

void main() {
  final heroes = GameCharacter.values.where((c) => c != GameCharacter.yako);

  test('the picture lists match the files', () {
    final files = {
      for (final f in Directory('assets/characters/yako').listSync())
        if (f.path.endsWith('.png'))
          f.uri.pathSegments.last.replaceAll('.png', ''),
    };
    expect(yakoPictures, files);
    for (final c in GameCharacter.values) {
      expect(File(c.portrait).existsSync(), isTrue, reason: c.name);
      expect(File(c.wavingPicture).existsSync(), isTrue, reason: c.name);
    }
  });

  test('the hero and Yako trade places, everyone else stays', () {
    for (final hero in heroes) {
      final cast = Cast(hero);
      expect(cast.playing(GameCharacter.yako), hero);
      expect(cast.playing(hero), GameCharacter.yako);
      expect(
        {for (final c in GameCharacter.values) cast.playing(c)}.length,
        GameCharacter.values.length,
      );
    }
  });

  test('every swapped picture exists and shows the right character', () {
    final assets = [
      for (final f in Directory('assets/characters').listSync(recursive: true))
        if (f.path.endsWith('.png') && !f.path.contains('character_sheet'))
          f.path,
    ];
    for (final hero in heroes) {
      for (final inStory in [false, true]) {
        final cast = Cast(hero, inStory: inStory);
        for (final asset in assets) {
          final shown = cast.picture(asset);
          expect(File(shown).existsSync(), isTrue, reason: '$asset: $shown');
          final role = GameCharacter.byName(owner(asset));
          if (role == null) {
            expect(shown, asset, reason: 'the animal friends never change');
            continue;
          }
          if (inStory || cast.playing(role) == role) {
            expect(owner(shown), cast.playing(role).name, reason: asset);
          }
        }
      }
      // The poses Yako takes beside every game always follow the hero.
      final cast = Cast(hero);
      for (final pose in ['pose_waving', 'react_star', 'learning_listening']) {
        expect(
          owner(cast.picture('assets/characters/yako/$pose.png')),
          hero.name,
        );
      }
    }
  });

  test('every painted scene has a version for every hero', () {
    for (final scene in [...paintedScenes, ...cousinStickers.keys]) {
      final asset = 'assets/pictures/$scene.png';
      expect(File(asset).existsSync(), isTrue, reason: asset);
      expect(Cast.standard.picture(asset), asset);
      for (final hero in heroes) {
        final shown = Cast(hero).picture(asset);
        expect(File(shown).existsSync(), isTrue, reason: shown);
        if (paintedScenes.contains(scene)) {
          expect(shown.split('/')[3], hero.name);
        }
      }
    }
    expect(
      const Cast(
        GameCharacter.fati,
      ).picture('assets/pictures/stickers/games/story_fati_apple.png'),
      'assets/pictures/heroes/yako/stickers_games_story_fati_apple.webp',
    );
    expect(
      const Cast(GameCharacter.fati).picture('assets/pictures/zoo/cat.png'),
      'assets/pictures/zoo/cat.png',
    );
  });

  test('the texts and clips name the cast', () {
    for (final locale in supportedAppLocales) {
      final plain = castLocalizations(locale, Cast.standard);
      for (final hero in heroes) {
        final l10n = castLocalizations(locale, Cast(hero));
        final name = (l10n as CastText).ownName(hero);
        for (final text in [l10n.fourInARowInstruction, l10n.sleepGoodbye]) {
          expect(text, contains(name));
          expect(text, isNot(contains(plain.storyNameYako)));
        }
        // Every story line has a text, with every hero.
        for (final text in storyStrings.values) {
          expect(text(l10n), isNotEmpty);
        }
      }
    }
    final en = castLocalizations(
      const Locale('en'),
      const Cast(GameCharacter.fati),
    );
    expect(en.homeGreeting, "Hello! I'm Fati. Let's play!");
    expect(en.storyFatiAppleTitle, "Yako's apple");
    expect(en.storyFatiApple2, 'Fati is hungry. Her tummy rumbles!');
    expect(en.storyFatiApple5, 'Fati and Yako eat together. Yum!');
    expect(en.storyJawharBall4, "Kick, Yako! Then it is Jawhar's turn.");
    expect(en.storyJawharBall1, 'Jawhar loves to play football.');
    expect(en.animCousinFati, 'Yako');
    final ar = castLocalizations(
      const Locale('ar'),
      const Cast(GameCharacter.jasmine),
    );
    expect(ar.storyFatiApple5, contains('تَأْكُلانِ'));
    expect(ar.storyJasmineTidy2, contains('يَفْعَلُ'));
  });

  test('only Yako and his cousins can be chosen', () {
    expect(
      [for (final c in GameCharacter.values) c.name],
      ['yako', 'fati', 'jasmine', 'jawhar', 'lyna'],
    );
    // A choice that is no longer offered falls back to Yako.
    expect(GameCharacter.byName('kiki'), isNull);
  });

  test('stories keep each character the same person on every page', () {
    for (final f in Directory('assets/content/stories').listSync()) {
      final story = Story.fromJson(
        jsonDecode(File(f.path).readAsStringSync()) as Map<String, dynamic>,
      );
      for (final hero in heroes) {
        final cast = Cast(hero).forActivity('story_${story.id}');
        for (final page in story.pages) {
          for (final c in page.characters) {
            expect(
              owner(cast.picture(characterAsset(c.who, c.picture))),
              cast.playing(GameCharacter.byName(c.who)!).name,
            );
          }
        }
      }
    }
  });

  test('each child keeps their own hero, and the voice follows', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final settings = AppSettings(db);
    expect(settings.needsHero, isFalse);
    final first = await settings.addProfile(
      name: 'A',
      ageBand: AgeBand.curiousMinds,
    );
    expect(settings.needsHero, isTrue);
    await settings.chooseHero(GameCharacter.fati);
    await settings.addProfile(name: 'B', ageBand: AgeBand.curiousMinds);
    expect(settings.needsHero, isTrue);
    await settings.chooseHero(GameCharacter.lyna);
    await settings.selectProfile(first.id);

    final again = await AppSettings.load(db);
    expect(again.cast, const Cast(GameCharacter.fati));

    final inner = _ClipVoice();
    final voice = CastVoice(inner, again);
    Future<void> say(String clip) =>
        voice.say(Utterance('', clips: [clip]), language: 'en');
    await say('assets/audio/en/ui/homeGreeting.mp3');
    await say('assets/audio/en/ui/storyFatiApple1.mp3');
    await say('assets/audio/en/ui/homeButton.mp3');
    await say('assets/audio/en/numbers/3.mp3');
    await again.chooseHero(GameCharacter.lyna);
    await say('assets/audio/en/ui/homeGreeting.mp3');
    await say('assets/audio/en/ui/friendMimiHello.mp3');
    expect(inner.clips, [
      'assets/audio/en/ui/castHello_fati.mp3',
      'assets/audio/en/ui/castHasApple_yako.mp3',
      'assets/audio/en/ui/homeButton.mp3',
      'assets/audio/en/numbers/3.mp3',
      'assets/audio/en/ui/castHello_lyna.mp3',
      'assets/audio/en/ui/friendMimiHello.mp3',
    ]);
  });

  testWidgets('pictures below the scope are the swapped files', (tester) async {
    const asset = 'assets/characters/yako/pose_waving.png';
    late AssetBundle bundle;
    await tester.pumpWidget(
      CastScope(
        cast: const Cast(GameCharacter.fati),
        child: Builder(
          builder: (context) {
            bundle = DefaultAssetBundle.of(context);
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.runAsync(() async {
      final shown = await bundle.load(asset);
      final fati = await rootBundle.load(
        'assets/characters/fati/pose_waving.png',
      );
      expect(shown.lengthInBytes, fati.lengthInBytes);
    });
  });
}
