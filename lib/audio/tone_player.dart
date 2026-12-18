import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'synth.dart';

/// Plays short synthesised instrument notes.
abstract class TonePlayer {
  /// Plays [note]; a [volume] below 1 plays it more quietly.
  Future<void> play(Timbre timbre, String note, {double volume = 1});
  Future<void> dispose();
}

/// Makes the tone player of a new activity screen. Tests replace it.
TonePlayer Function() createTonePlayer = DeviceTonePlayer.new;

/// Plays notes on a few audio players in turn, so quick taps can overlap.
class DeviceTonePlayer implements TonePlayer {
  DeviceTonePlayer({this._voices = 4});

  final int _voices;
  final List<AudioPlayer> _players = [];
  final Map<String, Uint8List> _cache = {};
  int _next = 0;

  @override
  Future<void> play(Timbre timbre, String note, {double volume = 1}) async {
    final bytes = _cache.putIfAbsent(
      '${timbre.name}:$note:$volume',
      () => Synth.note(timbre, note, volume: volume),
    );
    try {
      if (_players.length < _voices) {
        _players.add(AudioPlayer());
      }
      final player = _players[_next % _players.length];
      _next++;
      await player.stop();
      await player.play(BytesSource(bytes, mimeType: 'audio/wav'));
    } catch (error) {
      // No audio on this platform: every tap still bounces and glows.
      debugPrint('Tone failed: $error');
    }
  }

  @override
  Future<void> dispose() async {
    for (final player in _players) {
      try {
        await player.dispose();
      } catch (_) {}
    }
    _players.clear();
  }
}

/// Records the notes it was asked to play, as `timbre:note`, with
/// `@volume` added for quieter notes. Used in tests.
class RecordingTonePlayer implements TonePlayer {
  final List<String> played = [];

  @override
  Future<void> play(Timbre timbre, String note, {double volume = 1}) async {
    played.add('${timbre.name}:$note${volume == 1 ? '' : '@$volume'}');
  }

  @override
  Future<void> dispose() async {}
}
