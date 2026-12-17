import 'dart:convert';

import '../data/app_database.dart';

/// The stickers a child has earned: one sticker per activity, plus how many
/// times they finished it (shown as little stars). Kept on the device in the
/// settings table, one entry per child.
class StickerBook {
  StickerBook(this._db, this.profileId, [Map<String, int>? counts])
    : _counts = counts ?? {};

  final AppDatabase _db;
  final int? profileId;
  final Map<String, int> _counts;

  /// Stars shown under a sticker stop growing here.
  static const int maxStars = 5;

  static String keyFor(int? profileId) => 'stickers.${profileId ?? 0}';

  static Future<StickerBook> load(AppDatabase db, int? profileId) async {
    final saved = await db.readSetting(keyFor(profileId));
    final counts = <String, int>{};
    if (saved != null) {
      try {
        final json = jsonDecode(saved);
        if (json is Map) {
          for (final MapEntry(:key, :value) in json.entries) {
            if (key is String && value is int && value > 0) {
              counts[key] = value;
            }
          }
        }
      } on FormatException {
        // A damaged entry starts a fresh book rather than crashing.
      }
    }
    return StickerBook(db, profileId, counts);
  }

  bool has(String activityId) => (_counts[activityId] ?? 0) > 0;

  /// Times the activity was finished.
  int count(String activityId) => _counts[activityId] ?? 0;

  /// Stars to draw under the sticker, from 0 to [maxStars].
  int stars(String activityId) => count(activityId).clamp(0, maxStars);

  int get total => _counts.length;

  /// Records a finished activity. Returns true when the sticker is new.
  Future<bool> add(String activityId) async {
    final isNew = !has(activityId);
    _counts[activityId] = count(activityId) + 1;
    await _db.writeSetting(keyFor(profileId), jsonEncode(_counts));
    return isNew;
  }
}
