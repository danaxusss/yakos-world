import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:video_player/video_player.dart';

import 'tv_storage_io.dart' if (dart.library.js_interop) 'tv_storage_web.dart';

/// Where the videos a parent adds are kept: a private folder inside the app,
/// so they play with no network and survive the original being moved.
abstract class TvStorage {
  /// The storage of this device: app files, or the browser's private files.
  factory TvStorage.device() => createTvStorage();

  /// Copies [video] into the app as [name].
  Future<void> save(String name, XFile video);

  /// Bytes used by the video called [name].
  Future<int> size(String name);

  /// A JPEG picture of the video, or null if this device can't make one.
  Future<Uint8List?> thumbnail(String name);

  Future<void> delete(String name);

  /// A player for the video called [name], not initialised yet.
  Future<VideoPlayerController> open(String name);
}
