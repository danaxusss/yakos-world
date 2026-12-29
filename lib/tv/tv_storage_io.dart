import 'dart:io';

import 'package:fc_native_video_thumbnail/fc_native_video_thumbnail.dart';
import 'package:fc_native_video_thumbnail/fc_native_video_thumbnail_platform_interface.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

import 'tv_storage.dart';

TvStorage createTvStorage() => FileTvStorage();

/// Keeps videos in `yako_tv/` inside the app's private support folder.
class FileTvStorage implements TvStorage {
  FileTvStorage({this._root});

  /// The folder to use; tests pass a temporary one.
  final Directory? _root;

  Future<File> _file(String name) async {
    final root =
        _root ??
        Directory(
          p.join((await getApplicationSupportDirectory()).path, 'yako_tv'),
        );
    await root.create(recursive: true);
    return File(p.join(root.path, name));
  }

  @override
  Future<void> save(String name, XFile video) async {
    final target = await _file(name);
    // Copy under another name first: a full disk or a closed app never
    // leaves half a video behind that looks whole.
    final part = File('${target.path}.part');
    try {
      await File(video.path).copy(part.path);
      await part.rename(target.path);
    } catch (_) {
      if (part.existsSync()) await part.delete();
      rethrow;
    }
    await _dropPickerCopy(video.path);
  }

  /// Phones hand over a temporary copy of the picked video. Remove it, or
  /// every video would take its space twice.
  Future<void> _dropPickerCopy(String path) async {
    if (!Platform.isAndroid && !Platform.isIOS) return;
    try {
      final temp = await getTemporaryDirectory();
      if (p.isWithin(temp.path, path)) await File(path).delete();
    } on FileSystemException catch (e) {
      debugPrint('Picker copy stays: $e');
    }
  }

  @override
  Future<int> size(String name) async => (await _file(name)).length();

  @override
  Future<Uint8List?> thumbnail(String name) async {
    final path = (await _file(name)).path;
    // A few seconds in, past a black opening; the start for a short clip.
    for (final second in [4, 0]) {
      try {
        final bytes = await FcNativeVideoThumbnail().saveThumbnailToBytes(
          srcFile: path,
          width: 640,
          height: 640,
          at: FcVideoThumbnailTime(second, FcVideoThumbnailTimeUnit.seconds),
        );
        if (bytes != null) return bytes;
      } catch (e) {
        debugPrint('No picture of $name at $second s: $e');
      }
    }
    return null;
  }

  @override
  Future<void> delete(String name) async {
    final file = await _file(name);
    if (file.existsSync()) await file.delete();
  }

  @override
  Future<VideoPlayerController> open(String name) async =>
      VideoPlayerController.file(await _file(name));
}
