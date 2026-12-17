import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Something Yako says: the text, plus the recorded clips that say it.
///
/// When every clip exists, the clips are played in order. Otherwise the
/// device's text-to-speech reads [text] (prototype fallback until the voice
/// actors' recordings are in `assets/audio/`).
class Utterance {
  const Utterance(this.text, {this.clips = const []});

  final String text;

  /// Asset paths, for example `assets/audio/en/ui/praiseGreat.mp3`.
  final List<String> clips;
}

abstract class Voice {
  Future<void> say(Utterance utterance, {required String language});
  Future<void> stop();
  Future<void> dispose();
}

/// Plays recorded clips with audioplayers and falls back to on-device TTS.
class DeviceVoice implements Voice {
  DeviceVoice({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  final AudioPlayer _player = AudioPlayer();
  FlutterTts? _tts;
  Set<String>? _assets;
  int _generation = 0;

  static const Map<String, String> _ttsLanguages = {
    'en': 'en-US',
    'ar': 'ar',
    'fr': 'fr-FR',
  };

  Future<Set<String>> _knownAssets() async {
    if (_assets != null) return _assets!;
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(_bundle);
      _assets = manifest.listAssets().toSet();
    } catch (_) {
      _assets = {};
    }
    return _assets!;
  }

  @override
  Future<void> say(Utterance utterance, {required String language}) async {
    final generation = ++_generation;
    await stop(bumpGeneration: false);
    final assets = await _knownAssets();
    if (generation != _generation) return;

    final clips = utterance.clips;
    if (clips.isNotEmpty && clips.every(assets.contains)) {
      for (final clip in clips) {
        if (generation != _generation) return;
        try {
          final done = _player.onPlayerComplete.first;
          // audioplayers' AssetSource is relative to `assets/`.
          await _player.play(AssetSource(clip.replaceFirst('assets/', '')));
          await done;
        } catch (error) {
          debugPrint('Voice clip failed ($clip): $error');
          return;
        }
      }
      return;
    }
    await _speak(utterance.text, language);
  }

  Future<void> _speak(String text, String language) async {
    try {
      final tts = _tts ??= FlutterTts();
      await tts.setLanguage(_ttsLanguages[language] ?? language);
      // Slow and clear for young children.
      await tts.setSpeechRate(kIsWeb ? 0.8 : 0.4);
      await tts.setPitch(1.1);
      await tts.speak(text);
    } on MissingPluginException {
      // No TTS on this platform (for example Linux): stay silent; every tap
      // still has visual feedback.
    } catch (error) {
      debugPrint('TTS failed: $error');
    }
  }

  @override
  Future<void> stop({bool bumpGeneration = true}) async {
    if (bumpGeneration) _generation++;
    try {
      await _player.stop();
      await _tts?.stop();
    } catch (_) {
      // Ignore: nothing was playing or the plugin is missing.
    }
  }

  @override
  Future<void> dispose() async {
    await stop();
    await _player.dispose();
  }
}

/// A voice that records what it was asked to say. Used in tests.
class RecordingVoice implements Voice {
  final List<String> said = [];

  @override
  Future<void> say(Utterance utterance, {required String language}) async {
    said.add(utterance.text);
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}
}
