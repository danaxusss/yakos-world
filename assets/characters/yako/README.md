# Yako character art

Yako is the main character of Yako's World. This folder holds
his poses, expressions and icons as separate images with a transparent
background.

- The approved character sheet (second version of Yako, 2026-12-29) is
  `art/sheets/yako_character_sheet.jpg`. It is not bundled with the app.
- The images are cut from `art/sheets/yako_*.jpg` with
  `python3 tools/art/cut_sheet.py yako_turnaround yako_expressions ...`
  (see `tools/art/sheets.json`). `app_avatar` is `app_icon` at 384 px.

| Group | Files |
| --- | --- |
| Turnaround | `turnaround_front`, `turnaround_three_quarter_left`, `turnaround_side_left`, `turnaround_three_quarter_right`, `turnaround_back` |
| Expressions | `expression_happy`, `expression_laughing`, `expression_surprised`, `expression_thinking`, `expression_curious`, `expression_proud`, `expression_thumbs_up`, `expression_sleepy`, `expression_sad` |
| Action poses | `pose_waving`, `pose_pointing`, `pose_jumping`, `pose_clapping`, `pose_thumbs_up`, `pose_high_five`, `pose_running`, `pose_walking` |
| Learning poses | `learning_reading`, `learning_drawing`, `learning_counting`, `learning_listening` |
| Values and Islamic moments | `values_dua`, `values_sharing`, `values_giving`, `values_washing_hands`, `values_djellaba`, `values_ramadan_lantern` |
| Reactions | `react_try_again`, `react_star`, `react_shh`, `pose_pointing_up` |
| Music and art | `music_xylophone`, `music_drum`, `music_singing`, `art_painting` |
| Play | `play_magnifier`, `play_puzzle`, `play_tower`, `play_robot_tablet` |
| Out in the world | `world_boat`, `world_balloons`, `world_binoculars`, `world_shopping` |
| Noor and bedtime | `noor_reading_quran`, `noor_iftar_date`, `noor_eid_gift`, `life_sleeping` |
| App pieces | `app_icon`, `app_avatar` |

"Left" and "right" in the turnaround names mean the side of the picture Yako faces.

## Licence

These images are content and are licensed under CC BY-SA 4.0, like all content in
this repository (see `LICENSE-CONTENT.md`).
Copyright 2026 Nouredine and the Yako's World contributors.

## Motion (and the future Rive file)

Until an animator delivers a Rive file, `lib/widgets/yako_image.dart` moves
these PNGs in code: Yako reacts when his pose changes, breathes or sways while
waiting, and hops when a child taps him. Motion turns off when the device asks
for reduced motion.

When the Rive file arrives, save it as `assets/characters/yako/yako.riv` with:

- one artboard, `Yako`, feet at the bottom centre;
- one state machine, `Yako`;
- one trigger per value of `YakoMotion` (`lib/widgets/yako_motion.dart`):
  `idle`, `celebrate`, `encourage`, `think`, `wave`, `giggle`;
- one number input, `pose`, set to the index of `YakoPose` (the expression
  to show).

Screens only pick a `YakoPose` (and optionally a `YakoMotion`), so swapping
the renderer changes no screen.
