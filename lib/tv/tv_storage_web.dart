import 'dart:js_interop';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';
import 'package:web/web.dart' as web;

import 'tv_storage.dart';

TvStorage createTvStorage() => BrowserTvStorage();

/// Keeps videos in the browser's private file system for this site (OPFS).
/// Nothing is uploaded.
class BrowserTvStorage implements TvStorage {
  Future<web.FileSystemDirectoryHandle> _root() async {
    final top = await web.window.navigator.storage.getDirectory().toDart;
    return top
        .getDirectoryHandle(
          'yako_tv',
          web.FileSystemGetDirectoryOptions(create: true),
        )
        .toDart;
  }

  Future<web.File> _file(String name) async {
    final handle = await (await _root()).getFileHandle(name).toDart;
    return handle.getFile().toDart;
  }

  @override
  Future<void> save(String name, XFile video) async {
    final response = await web.window.fetch(video.path.toJS).toDart;
    final blob = await response.blob().toDart;
    final root = await _root();
    final handle = await root
        .getFileHandle(name, web.FileSystemGetFileOptions(create: true))
        .toDart;
    try {
      final out = await handle.createWritable().toDart;
      await out.write(blob).toDart;
      await out.close().toDart;
    } catch (_) {
      await root.removeEntry(name).toDart;
      rethrow;
    }
  }

  @override
  Future<int> size(String name) async => (await _file(name)).size;

  /// Draws one frame of the video on a canvas.
  @override
  Future<Uint8List?> thumbnail(String name) async {
    final url = web.URL.createObjectURL(await _file(name));
    final video = web.HTMLVideoElement()
      ..muted = true
      ..playsInline = true
      ..preload = 'auto'
      ..src = url;
    const wait = Duration(seconds: 10);
    try {
      await video.onLoadedData.first.timeout(wait);
      final seeked = video.onSeeked.first;
      video.currentTime = video.duration > 5 ? 4 : 0.1;
      await seeked.timeout(wait);
      if (video.videoWidth == 0) return null;
      const width = 640;
      final height = (width * video.videoHeight / video.videoWidth).round();
      final canvas = web.HTMLCanvasElement()
        ..width = width
        ..height = height;
      (canvas.getContext('2d')! as web.CanvasRenderingContext2D).drawImage(
        video,
        0,
        0,
        width,
        height,
      );
      final data = canvas.toDataURL('image/jpeg', 0.8.toJS);
      return Uri.parse(data).data?.contentAsBytes();
    } catch (e) {
      debugPrint('No picture of $name: $e');
      return null;
    } finally {
      video.removeAttribute('src');
      web.URL.revokeObjectURL(url);
    }
  }

  @override
  Future<void> delete(String name) async {
    try {
      await (await _root()).removeEntry(name).toDart;
    } catch (e) {
      debugPrint('Already gone: $name ($e)');
    }
  }

  // The object URL lives until the page closes; it only points at the file.
  @override
  Future<VideoPlayerController> open(String name) async =>
      VideoPlayerController.networkUrl(
        Uri.parse(web.URL.createObjectURL(await _file(name))),
      );
}
