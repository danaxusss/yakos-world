/// Yako's cousins. Their pictures are cut from character sheets laid out
/// like Yako's (see docs/characters/cousins.md).
enum Cousin {
  fati([
    'values_kitten',
    'values_giving_apple',
    'values_watering',
    'values_thank_you',
    'values_gift',
    'values_bubbles',
  ]),
  jasmine([
    'values_helping_hand',
    'values_tidying',
    'values_ramadan_lantern',
    'values_dua',
    'values_reading_green_book',
    'values_sharing_cookies',
  ]),
  jawhar([
    'values_sharing_ball',
    'values_helping_basket',
    'values_football',
    'values_teddy',
    'values_washing_hands',
    'values_plant',
  ]),

  /// The baby of the family. Her sheet has fewer pictures than the others',
  /// so the missing ones show the closest picture she has.
  lyna(
    [],
    size: 0.8,
    standIns: {
      'expression_thinking': 'expression_curious',
      'expression_proud': 'expression_clapping',
      'expression_thumbs_up': 'expression_laughing',
      'pose_clapping': 'pose_hugging_teddy',
      'pose_high_five': 'pose_waving',
      'pose_running': 'pose_walking',
      'learning_reading': 'pose_sitting',
      'learning_drawing': 'pose_sitting',
      'learning_counting': 'pose_pointing',
      'learning_listening': 'expression_curious',
    },
  );

  const Cousin(this.valuesPictures, {this.size = 1, this.standIns = const {}});

  /// This cousin's own values pictures, left to right on the sheet.
  final List<String> valuesPictures;

  /// Standing height beside the other cousins.
  final double size;

  /// Pictures shown in place of the ones this cousin does not have.
  final Map<String, String> standIns;

  /// Asset path of one picture, for example `cousinPoses.first`.
  String asset(String picture) =>
      'assets/characters/$name/${standIns[picture] ?? picture}.png';

  /// Round face for menus and badges.
  String get avatar => asset('app_avatar');
}

/// Pictures every cousin can show, named as in Yako's folder.
const List<String> cousinPoses = [
  'turnaround_front',
  'turnaround_three_quarter_left',
  'turnaround_side_left',
  'turnaround_three_quarter_right',
  'turnaround_back',
  'expression_happy',
  'expression_laughing',
  'expression_surprised',
  'expression_thinking',
  'expression_curious',
  'expression_proud',
  'expression_thumbs_up',
  'expression_sleepy',
  'expression_sad',
  'pose_waving',
  'pose_pointing',
  'pose_jumping',
  'pose_clapping',
  'pose_thumbs_up',
  'pose_high_five',
  'pose_running',
  'pose_walking',
  'learning_reading',
  'learning_drawing',
  'learning_counting',
  'learning_listening',
  'app_avatar',
];
