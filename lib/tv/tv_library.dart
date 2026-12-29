import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:video_player/video_player.dart';

import '../data/app_database.dart';
import 'tv_storage.dart';

/// One video on Yako TV: either shipped with the app or added by a parent.
sealed class TvVideo {
  const TvVideo({required this.id});

  final String id;

  /// The name under the picture, in [language] when there is one.
  String titleIn(String language);
}

/// A video that comes with the app, listed in [TvLibrary.manifestPath].
class IncludedVideo extends TvVideo {
  const IncludedVideo({
    required super.id,
    required this.asset,
    required this.picture,
    required this.titles,
    this.testing = false,
  });

  factory IncludedVideo.fromJson(Map<String, dynamic> json) => IncludedVideo(
    id: json['id'] as String,
    asset: json['video'] as String,
    picture: json['picture'] as String,
    titles: (json['title'] as Map).cast<String, String>(),
    testing: json['testing'] == true,
  );

  final String asset;
  final String picture;
  final Map<String, String> titles;

  /// Waiting for the rights holder's permission: the file is not in the
  /// repository, so only private test builds have it.
  final bool testing;

  @override
  String titleIn(String language) => titles[language] ?? titles['en']!;
}

/// A video a parent copied into the app.
class AddedVideo extends TvVideo {
  const AddedVideo({
    required super.id,
    required this.file,
    required this.title,
    required this.bytes,
    this.thumbnail,
  });

  factory AddedVideo.fromJson(Map<String, dynamic> json) => AddedVideo(
    id: json['id'] as String,
    file: json['file'] as String,
    title: json['title'] as String,
    bytes: json['bytes'] as int,
    thumbnail: switch (json['thumbnail']) {
      final String data => base64Decode(data),
      _ => null,
    },
  );

  /// Name inside [TvStorage].
  final String file;
  final String title;
  final int bytes;
  final Uint8List? thumbnail;

  Map<String, dynamic> toJson() => {
    'id': id,
    'file': file,
    'title': title,
    'bytes': bytes,
    if (thumbnail != null) 'thumbnail': base64Encode(thumbnail!),
  };

  AddedVideo renamed(String title) => AddedVideo(
    id: id,
    file: file,
    title: title,
    bytes: bytes,
    thumbnail: thumbnail,
  );

  @override
  String titleIn(String language) => title;
}

/// The videos on Yako TV, and where the child stopped watching each one.
/// Everything is on the device.
class TvLibrary extends ChangeNotifier {
  TvLibrary(this._db, {TvStorage? storage, this._included = const []})
    : _storage = storage ?? TvStorage.device();

  static const String manifestPath = 'assets/content/tv/videos.json';
  static const String addedKey = 'tv.added';
  static const String hiddenKey = 'tv.hidden';
  static const String positionsKey = 'tv.positions';

  /// Video files every platform's player knows.
  static const List<String> extensions = ['mp4', 'm4v', 'mov'];

  final AppDatabase _db;
  final TvStorage _storage;
  final List<IncludedVideo> _included;
  List<AddedVideo> _added = [];
  Set<String> _hidden = {};
  Map<String, int> _positions = {};

  List<IncludedVideo> get included => List.unmodifiable(_included);
  List<AddedVideo> get added => List.unmodifiable(_added);

  bool isHidden(IncludedVideo video) => _hidden.contains(video.id);

  /// What the child can pick from: the parent's own videos first.
  List<TvVideo> get shelf => [
    ..._added,
    for (final v in _included)
      if (!isHidden(v)) v,
  ];

  static List<IncludedVideo> parseManifest(String text) => [
    for (final v
        in (jsonDecode(text) as Map<String, dynamic>)['videos'] as List)
      IncludedVideo.fromJson(v as Map<String, dynamic>),
  ];

  /// Leaves out testing videos that are not in this build.
  static List<IncludedVideo> bundled(
    List<IncludedVideo> videos,
    Set<String> assets,
  ) => [
    for (final v in videos)
      if (!v.testing || assets.contains(v.asset)) v,
  ];

  static Future<TvLibrary> load(
    AppDatabase db, {
    TvStorage? storage,
    AssetBundle? bundle,
  }) async {
    final assets = bundle ?? rootBundle;
    var videos = parseManifest(await assets.loadString(manifestPath));
    if (videos.any((v) => v.testing)) {
      final files = await AssetManifest.loadFromAssetBundle(assets);
      videos = bundled(videos, files.listAssets().toSet());
    }
    final library = TvLibrary(db, storage: storage, included: videos);
    final added = await db.readSetting(addedKey);
    final hidden = await db.readSetting(hiddenKey);
    final positions = await db.readSetting(positionsKey);
    if (added != null) {
      library._added = [
        for (final v in jsonDecode(added) as List)
          AddedVideo.fromJson(v as Map<String, dynamic>),
      ];
    }
    if (hidden != null) {
      library._hidden = (jsonDecode(hidden) as List).cast<String>().toSet();
    }
    if (positions != null) {
      library._positions = (jsonDecode(positions) as Map).cast<String, int>();
    }
    return library;
  }

  /// Copies [videos] into the app, one by one. Returns the names of the
  /// files that could not be copied, for example because the disk is full.
  Future<List<String>> add(List<XFile> videos) async {
    final failed = <String>[];
    for (final video in videos) {
      final extension = p.extension(video.name).toLowerCase();
      if (!extensions.contains(extension.replaceFirst('.', ''))) {
        failed.add(video.name);
        continue;
      }
      final id = 'v${DateTime.now().microsecondsSinceEpoch}';
      final file = '$id$extension';
      try {
        await _storage.save(file, video);
        _added = [
          ..._added,
          AddedVideo(
            id: id,
            file: file,
            title: titleFromFileName(video.name),
            bytes: await _storage.size(file),
            thumbnail: await _storage.thumbnail(file),
          ),
        ];
        notifyListeners();
        await _saveAdded();
      } catch (e) {
        debugPrint('Video not added: $e');
        failed.add(video.name);
      }
    }
    return failed;
  }

  /// `my_holiday-video.mp4` becomes `my holiday-video`.
  static String titleFromFileName(String name) {
    final title = p
        .basenameWithoutExtension(name)
        .replaceAll('_', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return title.isEmpty ? name : title;
  }

  Future<void> rename(AddedVideo video, String title) async {
    final name = title.trim();
    if (name.isEmpty) return;
    _added = [for (final v in _added) v.id == video.id ? v.renamed(name) : v];
    notifyListeners();
    await _saveAdded();
  }

  /// Removes a parent's video from the app. The original file stays.
  Future<void> remove(AddedVideo video) async {
    _added = [
      for (final v in _added)
        if (v.id != video.id) v,
    ];
    _positions.remove(video.id);
    notifyListeners();
    await _saveAdded();
    await _savePositions();
    await _storage.delete(video.file);
  }

  Future<void> setHidden(IncludedVideo video, bool hidden) async {
    hidden ? _hidden.add(video.id) : _hidden.remove(video.id);
    notifyListeners();
    await _db.writeSetting(hiddenKey, jsonEncode(_hidden.toList()));
  }

  /// Where to go on watching [video].
  Duration positionOf(TvVideo video) =>
      Duration(seconds: _positions[video.id] ?? 0);

  /// Remembers where the child stopped; zero starts over next time.
  Future<void> savePosition(TvVideo video, Duration position) async {
    if (position.inSeconds == 0) {
      _positions.remove(video.id);
    } else {
      _positions[video.id] = position.inSeconds;
    }
    await _savePositions();
  }

  /// A player for [video], not initialised yet.
  Future<VideoPlayerController> open(TvVideo video) async => switch (video) {
    IncludedVideo(:final asset) => VideoPlayerController.asset(asset),
    AddedVideo(:final file) => await _storage.open(file),
  };

  Future<void> _saveAdded() => _db.writeSetting(
    addedKey,
    jsonEncode([for (final v in _added) v.toJson()]),
  );

  Future<void> _savePositions() =>
      _db.writeSetting(positionsKey, jsonEncode(_positions));
}
