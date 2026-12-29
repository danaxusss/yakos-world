import 'package:flutter/foundation.dart';
import 'package:video_player_media_kit/video_player_media_kit.dart';
// The package registers this player but does not export it.
// ignore: implementation_imports
import 'package:video_player_media_kit/src/media_kit_video_player.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

/// Android, iOS, macOS and the web play video themselves; Windows and Linux
/// use libmpv. Call once before the first video.
void startDesktopVideo() {
  if (kIsWeb ||
      (defaultTargetPlatform != TargetPlatform.windows &&
          defaultTargetPlatform != TargetPlatform.linux)) {
    return;
  }
  try {
    VideoPlayerMediaKit.ensureInitialized(windows: true, linux: true);
    VideoPlayerPlatform.instance = _ForgivingVideoPlayer();
  } catch (e) {
    // Only Yako TV needs it: the rest of the app works without.
    debugPrint('No video player: $e');
  }
}

/// libmpv reports every hiccup as an error: a computer without speakers, one
/// damaged frame. `video_player` would then give up on a video that is still
/// playing. A file that can't be opened at all is noticed by the screen,
/// because it never becomes ready.
class _ForgivingVideoPlayer extends MediaKitVideoPlayer {
  @override
  Stream<VideoEvent> videoEventsFor(int playerId) => super
      .videoEventsFor(playerId)
      .handleError((Object e) => debugPrint('Video hiccup: $e'));
}
