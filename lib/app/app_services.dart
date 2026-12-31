import 'package:flutter/widgets.dart';

import '../audio/sounds.dart';
import '../audio/voice.dart';
import '../characters/cast.dart';
import '../data/app_database.dart';
import '../parent/parent_settings.dart';
import '../profiles/age_band.dart';
import '../tv/tv_library.dart';

/// The languages the app ships with, in order of priority.
const List<Locale> supportedAppLocales = [
  Locale('en'),
  Locale('ar'),
  Locale('fr'),
];

/// App-wide settings and child profiles that the UI listens to.
class AppSettings extends ChangeNotifier {
  AppSettings(
    this._db, {
    this._locale = const Locale('en'),
    List<Profile> profiles = const [],
    this._activeProfileId,
    Map<int, GameCharacter> heroes = const {},
    ParentSettings? parent,
  }) : _heroes = Map.of(heroes),
       _profiles = List.of(profiles),
       parent = parent ?? ParentSettings(_db) {
    // Screens that listen to the app settings also follow parent choices.
    this.parent.addListener(notifyListeners);
  }

  static const String localeKey = 'locale';
  static const String activeProfileKey = 'activeProfileId';

  /// Where the main character of child [profileId] is kept.
  static String heroKey(int profileId) => 'hero.$profileId';

  final AppDatabase _db;

  /// Parent choices: Noor Garden, sound, contrast, daily time limit.
  final ParentSettings parent;
  Locale _locale;
  List<Profile> _profiles;
  int? _activeProfileId;
  final Map<int, GameCharacter> _heroes;

  Locale get locale => _locale;
  List<Profile> get profiles => List.unmodifiable(_profiles);
  bool get canAddProfile => _profiles.length < AppDatabase.maxProfiles;

  /// The child who is playing, or null before the first profile is made.
  Profile? get activeProfile {
    for (final p in _profiles) {
      if (p.id == _activeProfileId) return p;
    }
    return _profiles.isEmpty ? null : _profiles.first;
  }

  AgeBand get ageBand =>
      AgeBand.fromName(activeProfile?.ageBand ?? AgeBand.curiousMinds.name);

  /// Who plays whom for the child who is playing.
  Cast get cast => Cast(_heroes[activeProfile?.id] ?? GameCharacter.yako);

  /// Whether the child who is playing still has to choose a main character.
  bool get needsHero {
    final player = activeProfile;
    return player != null && !_heroes.containsKey(player.id);
  }

  /// Makes [hero] the main character of the child who is playing.
  Future<void> chooseHero(GameCharacter hero) async {
    final player = activeProfile;
    if (player == null) return;
    _heroes[player.id] = hero;
    notifyListeners();
    await _db.writeSetting(heroKey(player.id), hero.name);
  }

  static Future<AppSettings> load(AppDatabase db) async {
    final code = await db.readSetting(localeKey);
    final match = supportedAppLocales.where((l) => l.languageCode == code);
    final profiles = await db.allProfiles();
    final heroes = <int, GameCharacter>{};
    for (final p in profiles) {
      final hero = GameCharacter.byName(await db.readSetting(heroKey(p.id)));
      if (hero != null) heroes[p.id] = hero;
    }
    return AppSettings(
      db,
      heroes: heroes,
      locale: match.isEmpty ? supportedAppLocales.first : match.first,
      profiles: profiles,
      activeProfileId: int.tryParse(
        await db.readSetting(activeProfileKey) ?? '',
      ),
      parent: await ParentSettings.load(db),
    );
  }

  Future<Profile> addProfile({
    required String name,
    required AgeBand ageBand,
    int avatar = 0,
  }) async {
    final profile = await _db.addProfile(
      name: name,
      ageBand: ageBand.name,
      avatar: avatar,
    );
    _profiles = await _db.allProfiles();
    await selectProfile(profile.id);
    return profile;
  }

  Future<void> updateProfile(Profile profile) async {
    await _db.updateProfile(profile);
    _profiles = await _db.allProfiles();
    notifyListeners();
  }

  Future<void> deleteProfile(int id) async {
    await _db.deleteProfile(id);
    _profiles = await _db.allProfiles();
    if (_activeProfileId == id) {
      _activeProfileId = _profiles.isEmpty ? null : _profiles.first.id;
    }
    notifyListeners();
  }

  Future<void> selectProfile(int id) async {
    _activeProfileId = id;
    notifyListeners();
    await _db.writeSetting(activeProfileKey, '$id');
  }

  Future<void> setLocale(Locale locale) async {
    if (locale == _locale) return;
    _locale = locale;
    notifyListeners();
    await _db.writeSetting(localeKey, locale.languageCode);
  }
}

/// Gives every screen access to the database, voice and settings.
class AppServices extends InheritedWidget {
  AppServices({
    super.key,
    required this.db,
    required this.voice,
    required this.settings,
    Sounds? sounds,
    TvLibrary? tv,
    required super.child,
  }) : sounds = sounds ?? RecordingSounds(),
       tv = tv ?? TvLibrary(db);

  final AppDatabase db;
  final Voice voice;
  final AppSettings settings;

  /// Sound effects and music.
  final Sounds sounds;

  /// The videos on Yako TV. Empty unless given.
  final TvLibrary tv;

  /// Null in widget tests that build a widget on its own.
  static AppServices? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppServices>();

  static AppServices of(BuildContext context) {
    final services = context.dependOnInheritedWidgetOfExactType<AppServices>();
    assert(services != null, 'No AppServices above this context.');
    return services!;
  }

  @override
  bool updateShouldNotify(AppServices oldWidget) =>
      db != oldWidget.db ||
      voice != oldWidget.voice ||
      settings != oldWidget.settings ||
      sounds != oldWidget.sounds ||
      tv != oldWidget.tv;
}
