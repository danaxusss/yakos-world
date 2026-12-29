import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';
import 'package:yakos_world/intro/video_intro.dart';

/// A video player that "plays" without a picture. What the opening does is
/// logged with "intro" in front.
class FakeVideoPlatform extends VideoPlayerPlatform {
  final List<StreamController<VideoEvent>> players = [];
  final List<String> log = [];
  bool broken = false;
  bool introBroken = false;
  int? intro;
  Duration position = Duration.zero;

  void _log(int id, String what) => log.add(id == intro ? 'intro $what' : what);

  @override
  Future<void> init() async {}
  @override
  Future<int?> createWithOptions(VideoCreationOptions options) async {
    players.add(StreamController.broadcast());
    final id = players.length - 1;
    if (options.dataSource.asset == VideoIntro.asset) intro = id;
    return id;
  }

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) {
    scheduleMicrotask(() {
      if (playerId == intro ? introBroken : broken) {
        players[playerId].addError(
          PlatformException(code: 'x', message: 'bad file'),
        );
      } else {
        players[playerId].add(
          VideoEvent(
            eventType: VideoEventType.initialized,
            duration: const Duration(minutes: 20),
            size: const Size(640, 360),
          ),
        );
      }
    });
    return players[playerId].stream;
  }

  void endIntro() =>
      players[intro!].add(VideoEvent(eventType: VideoEventType.completed));

  @override
  Future<void> play(int playerId) async => _log(playerId, 'play');
  @override
  Future<void> pause(int playerId) async => _log(playerId, 'pause');
  @override
  Future<void> seekTo(int playerId, Duration to) async {
    if (playerId == intro) return;
    position = to;
    log.add('seek ${to.inSeconds}');
  }

  @override
  Future<Duration> getPosition(int playerId) async =>
      playerId == intro ? Duration.zero : position;
  @override
  Future<void> setVolume(int playerId, double volume) async =>
      _log(playerId, 'volume $volume');
  @override
  Future<void> setLooping(int playerId, bool looping) async {}
  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async {}
  @override
  Future<void> dispose(int playerId) async => _log(playerId, 'dispose');
  @override
  Widget buildViewWithOptions(VideoViewOptions options) =>
      const ColoredBox(color: Color(0xFF0000FF));
}
