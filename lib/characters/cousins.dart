/// Yako's cousins. Their pictures are cut from character sheets laid out
/// like Yako's (see assets/characters/COUSINS.md).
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
  ]);

  const Cousin(this.valuesPictures);

  /// This cousin's own values pictures, left to right on the sheet.
  final List<String> valuesPictures;

  /// Asset path of one picture, for example `cousinPoses.first`.
  String asset(String picture) => 'assets/characters/$name/$picture.png';

  /// Round face for menus and badges.
  String get avatar => asset('app_avatar');
}

/// Pictures every cousin has, named as in Yako's folder.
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
