import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/audio/settings_voice.dart';
import 'package:yakos_world/audio/voice.dart';
import 'package:yakos_world/data/app_database.dart';
import 'package:yakos_world/parent/parent_settings.dart';
import 'package:yakos_world/profiles/age_band.dart';
import 'package:yakos_world/widgets/big_pointer.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('defaults: Noor Garden and sound on, limits by age', () async {
    final s = await ParentSettings.load(db);
    expect(s.noorGarden, isTrue);
    expect(s.sound, isTrue);
    expect(s.highContrast, isFalse);
    expect(s.allGames, isFalse);
    expect(s.kidLock, isTrue);
    expect(s.pointerSize, PointerSize.normal);
    expect(s.dailyLimitFor(AgeBand.littleExplorers), Duration(minutes: 20));
    expect(s.dailyLimitFor(AgeBand.curiousMinds), Duration(minutes: 20));
    expect(s.dailyLimitFor(AgeBand.youngLearners), Duration(minutes: 30));
    expect(s.dailyLimitFor(AgeBand.brightStars), Duration(minutes: 30));
  });

  test('choices are saved and loaded again', () async {
    final s = await ParentSettings.load(db);
    await s.setNoorGarden(false);
    await s.setSound(false);
    await s.setHighContrast(true);
    await s.setAllGames(true);
    await s.setKidLock(false);
    await s.setPointerSize(PointerSize.huge);
    await s.setDailyLimit(45);
    final again = await ParentSettings.load(db);
    expect(again.noorGarden, isFalse);
    expect(again.sound, isFalse);
    expect(again.highContrast, isTrue);
    expect(again.allGames, isTrue);
    expect(again.kidLock, isFalse);
    expect(again.pointerSize, PointerSize.huge);
    expect(again.dailyLimitFor(AgeBand.littleExplorers), Duration(minutes: 45));

    await again.setDailyLimit(0);
    expect(again.dailyLimitFor(AgeBand.brightStars), isNull);
    await again.setDailyLimit(null);
    final third = await ParentSettings.load(db);
    expect(third.dailyLimitChoice, isNull);
    expect(third.dailyLimitFor(AgeBand.brightStars), Duration(minutes: 30));
  });

  test('voice is silent while sound is off', () async {
    final s = ParentSettings(db);
    final inner = RecordingVoice();
    final voice = SettingsVoice(inner, s);
    await voice.say(const Utterance('one'), language: 'en');
    await s.setSound(false);
    await voice.say(const Utterance('two'), language: 'en');
    await s.setSound(true);
    await voice.say(const Utterance('three'), language: 'en');
    expect(inner.said, ['one', 'three']);
  });
}
