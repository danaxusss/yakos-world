import 'dart:math';

import '../content/letter_sounds_pack.dart';
import '../data/app_database.dart';

/// Counts the games played with a pack, so a pack that rotates its sets
/// brings new letters each game. [game] keeps two games on one pack apart.
String setTurnKey(String game, String language, int? profileId) =>
    'set_turn.$game.$language.${profileId ?? 0}';

/// The letters for the next game of [game]: from the sets the child has not
/// mastered yet, the next one in turn when the pack rotates its sets, else the
/// first one. Once all are mastered, any set, for review.
Future<List<LetterItem>> nextLetters(
  AppDatabase db,
  LetterSoundsPack pack, {
  required String game,
  int? profileId,
  Random? random,
}) async {
  final mastered = <String>{};
  for (final item in pack.items) {
    if (await db.isSkillMastered(pack.skillId(item), profileId: profileId)) {
      mastered.add(item.id);
    }
  }
  var turn = 0;
  if (pack.rotateSets) {
    final key = setTurnKey(game, pack.language, profileId);
    turn = max(0, int.tryParse(await db.readSetting(key) ?? '') ?? 0);
    await db.writeSetting(key, '${turn + 1}');
  }
  final review = (random ?? Random()).nextInt(pack.setCount);
  return pack.setItems(
    pack.currentSet(mastered, turn: turn, reviewIndex: review),
  );
}
