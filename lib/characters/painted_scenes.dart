import 'cast.dart';

/// Pictures in `assets/pictures/` (without `.png`) with Yako painted into
/// them. Each has a version for every cousin, where the cousin takes Yako's
/// place and Yako takes the cousin's.
const Set<String> paintedScenes = {
  'noor/dua/eating',
  'noor/dua/leaving_home',
  'noor/dua/sleeping',
  'noor/dua/waking',
  'noor/kind/carry',
  'noor/kind/eat_dirty',
  'noor/kind/give',
  'noor/kind/grab',
  'noor/kind/help',
  'noor/kind/keep',
  'noor/kind/play',
  'noor/kind/share',
  'noor/kind/thanks',
  'noor/kind/walk_away',
  'noor/kind/walk_past',
  'noor/kind/wash',
  'noor/salah/jalsa',
  'noor/salah/qiyam',
  'noor/salah/ruku',
  'noor/salah/sujud',
  'noor/salah/takbir',
  'noor/salah/taslim',
  'noor/v2/eid_visit',
  'noor/wudu/arms',
  'noor/wudu/bismillah',
  'noor/wudu/ears',
  'noor/wudu/face',
  'noor/wudu/feet',
  'noor/wudu/head',
  'noor/wudu/mouth',
  'noor/wudu/nose',
  'stickers/games/values_feelings',
  'stickers/games/values_manners',
  'values/deed_animals',
  'values/deed_clean',
  'values/deed_help',
  'values/deed_plants',
  'values/deed_share',
  'values/deed_thanks',
  'values/deed_tidy',
  'values/feel_balloon',
  'values/feel_bedtime',
  'values/feel_drawing',
  'values/feel_park',
  'values/feel_present',
  'values/feel_puzzle',
  'values/feel_tower',
  'values/help_set_table',
  'values/help_share_snack',
  'values/help_tidy_toys',
  'values/help_water_plant',
  'values/scene_bump',
  'values/scene_coat',
  'values/scene_djellaba',
  'values/scene_market',
  'values/scene_neighbour',
  'values/scene_new_friend',
  'values/scene_school',
  'values/scene_spill',
  'values/scene_talking',
  'values/scene_toy',
  'values/scene_water',
  'values/step_bloom',
  'values/step_bread',
  'values/step_break_bread',
  'values/step_call_family',
  'values/step_carry_can',
  'values/step_close_lid',
  'values/step_eat_together',
  'values/step_fill_can',
  'values/step_give_piece',
  'values/step_in_box',
  'values/step_on_shelf',
  'values/step_pick_up',
  'values/step_plates',
  'values/step_pour',
  'values/step_tablecloth',
  'values/step_wash_hands',
  'values/word_excuse_me',
  'values/word_hello',
  'values/word_please',
  'values/word_sorry',
  'values/word_thank_you',
};

/// Stickers that show one of the cousins: Yako has his own version for when
/// he plays that cousin.
const Map<String, GameCharacter> cousinStickers = {
  'stickers/games/story_fati_apple': GameCharacter.fati,
  'stickers/games/story_jasmine_tidy': GameCharacter.jasmine,
  'stickers/games/story_jawhar_ball': GameCharacter.jawhar,
};

/// [scene] painted with [character] in the lead.
String paintedSceneFor(GameCharacter character, String scene) =>
    'assets/pictures/heroes/${character.name}/'
    '${scene.replaceAll('/', '_')}.webp';

/// The painted picture to show instead of [asset] when [hero] is the main
/// character.
String paintedPicture(GameCharacter hero, String asset) {
  const start = 'assets/pictures/', end = '.png';
  if (hero == GameCharacter.yako) return asset;
  if (!asset.startsWith(start) || !asset.endsWith(end)) return asset;
  final scene = asset.substring(start.length, asset.length - end.length);
  if (paintedScenes.contains(scene)) return paintedSceneFor(hero, scene);
  if (cousinStickers[scene] == hero) {
    return paintedSceneFor(GameCharacter.yako, scene);
  }
  return asset;
}
