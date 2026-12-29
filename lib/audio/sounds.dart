import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'sfx_limiter.dart';

/// Short sound effects, made by `tools/audio/make_sounds.py`.
enum Sfx {
  /// Any button or object tap.
  tap,

  /// A right answer.
  correct(null, 3),

  /// A wrong answer: soft and friendly, never a buzzer.
  tryAgain('try_again'),

  /// A finished round or game.
  celebrate,

  /// A star or sticker earned.
  star,

  /// Yako or a friend is tapped.
  giggle(null, 3),

  /// Moving between screens or islands.
  whoosh,

  /// A card turns over.
  flip,

  /// The jingle of the logo intro (`tools/intro/make_intro_sound.py`).
  intro;

  const Sfx([this._file, this.variants = 1]);
  final String? _file;

  /// How many versions there are (`tools/audio/make_variants.py`), played in
  /// turn so a common sound is not the same every time.
  final int variants;

  String get assetPath => variantPath(0);

  /// The file of version [i], counted from 0.
  String variantPath(int i) =>
      'assets/audio/sfx/${_file ?? name}${i == 0 ? '' : '_${i + 1}'}.wav';
}

/// Sound effects and background music. Parents can turn each off.
abstract class Sounds extends ChangeNotifier {
  static const String effectsKey = 'sound.effects';
  static const String musicKey = 'sound.music';

  bool get effectsOn;
  bool get musicOn;

  /// The parent area's main "Voice and sounds" switch. When false, nothing
  /// plays, whatever [effectsOn] and [musicOn] say.
  bool get allowed;
  set allowed(bool value);
  Future<void> setEffectsOn(bool on);
  Future<void> setMusicOn(bool on);

  /// Plays [sfx], or something quieter if it was just heard ([SfxLimiter]).
  void play(Sfx sfx);

  /// Cuts off effects that are still sounding (a skipped intro).
  void stopEffects() {}

  /// Starts (or keeps) the background loop, if music is on.
  void startMusic();
  void stopMusic();
}

/// Stores the two switches; subclasses make the noise.
abstract class _StoredSounds extends Sounds {
  _StoredSounds({this.effectsOn = true, this.musicOn = true, this.save});

  /// Writes a setting (key, 'true'/'false'), for example to the database.
  final Future<void> Function(String key, String value)? save;

  @override
  bool effectsOn;
  @override
  bool musicOn;
  final SfxLimiter _limiter = SfxLimiter();
  bool _musicWanted = false;
  bool _allowed = true;

  @override
  bool get allowed => _allowed;

  @override
  set allowed(bool value) {
    if (value == _allowed) return;
    _allowed = value;
    if (!value) {
      stopPlayingMusic();
    } else if (musicOn && _musicWanted) {
      startPlayingMusic();
    }
  }

  @override
  Future<void> setEffectsOn(bool on) async {
    effectsOn = on;
    notifyListeners();
    await save?.call(Sounds.effectsKey, '$on');
  }

  @override
  Future<void> setMusicOn(bool on) async {
    musicOn = on;
    if (on && _musicWanted && _allowed) {
      startPlayingMusic();
    } else if (!on) {
      stopPlayingMusic();
    }
    notifyListeners();
    await save?.call(Sounds.musicKey, '$on');
  }

  @override
  void play(Sfx sfx) {
    if (!effectsOn || !_allowed) return;
    final admitted = _limiter.admit(sfx);
    if (admitted != null) playEffect(admitted);
  }

  @override
  void startMusic() {
    _musicWanted = true;
    if (musicOn && _allowed) startPlayingMusic();
  }

  @override
  void stopMusic() {
    _musicWanted = false;
    stopPlayingMusic();
  }

  @protected
  void playEffect(Sfx sfx);
  @protected
  void startPlayingMusic();
  @protected
  void stopPlayingMusic();
}

/// Real sound through audioplayers. Fails silently on platforms without audio.
class DeviceSounds extends _StoredSounds {
  DeviceSounds({super.effectsOn, super.musicOn, super.save});

  static const String musicAsset = 'audio/music/good_morning.mp3';

  /// Quiet, so Yako's voice is always clear above it.
  static const double musicVolume = 0.18;

  // A few players so quick taps can overlap.
  final List<AudioPlayer> _effects = List.generate(
    3,
    (_) => AudioPlayer()..setPlayerMode(PlayerMode.lowLatency),
  );
  int _next = 0;
  final Map<Sfx, int> _plays = {};
  AudioPlayer? _music;
  bool _musicPlaying = false;

  @override
  void playEffect(Sfx sfx) {
    final player = _effects[_next];
    _next = (_next + 1) % _effects.length;
    final count = _plays[sfx] = (_plays[sfx] ?? -1) + 1;
    final path = sfx.variantPath(count % sfx.variants);
    // audioplayers' AssetSource is relative to `assets/`.
    player
        .play(AssetSource(path.replaceFirst('assets/', '')))
        .catchError((Object e) => debugPrint('Sound failed ($sfx): $e'));
  }

  @override
  void stopEffects() {
    for (final p in _effects) {
      p.stop().catchError((Object e) => debugPrint('Stop failed: $e'));
    }
  }

  @override
  Future<void> startPlayingMusic() async {
    if (_musicPlaying) return;
    _musicPlaying = true;
    try {
      final music = _music ??= AudioPlayer();
      await music.setReleaseMode(ReleaseMode.loop);
      await music.play(AssetSource(musicAsset), volume: musicVolume);
    } catch (e) {
      debugPrint('Music failed: $e');
    }
  }

  @override
  Future<void> stopPlayingMusic() async {
    if (!_musicPlaying) return;
    _musicPlaying = false;
    try {
      await _music?.pause();
    } catch (_) {}
  }

  @override
  void dispose() {
    for (final p in _effects) {
      p.dispose();
    }
    _music?.dispose();
    super.dispose();
  }
}

/// Records what would have played. Used in tests and as the default.
class RecordingSounds extends _StoredSounds {
  RecordingSounds({super.effectsOn, super.musicOn, super.save});

  final List<Sfx> played = [];
  bool musicPlaying = false;

  @override
  void playEffect(Sfx sfx) => played.add(sfx);
  @override
  void startPlayingMusic() => musicPlaying = true;
  @override
  void stopPlayingMusic() => musicPlaying = false;
}
