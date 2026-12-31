# Yako's cousins

Fati, Jasmine, Jawhar and baby Lyna are Yako's cousins. Each of the first
three folders holds the
approved character sheet (`character_sheet.png`, from Nouredine,
2026-12-17) and the separate pictures cut from it with
`tools/art/cut_character_sheet.py`. The layout and file names match
Yako's folder; only the values row differs.

| Cousin | Look | Values pictures |
| --- | --- | --- |
| Fati | about 3, pink pinafore, curly bun with a pink bow | `values_kitten`, `values_giving_apple`, `values_watering`, `values_thank_you`, `values_gift`, `values_bubbles` |
| Jasmine | about 6, red glasses, braids, yellow top, teal skirt | `values_helping_hand`, `values_tidying`, `values_ramadan_lantern`, `values_dua`, `values_reading_green_book`, `values_sharing_cookies` |
| Jawhar | about 6, cream T-shirt with a sun, rolled jeans | `values_sharing_ball`, `values_helping_basket`, `values_football`, `values_teddy`, `values_washing_hands`, `values_plant` |

These three folders also have the turnaround, expressions, action poses,
learning poses and `app_avatar`, named as in `assets/characters/yako/`.

The sheets were delivered at 1122 x 1402 px, so the cut pictures are
small (about 120 to 230 px tall). A 4K export of the same sheets can be
cut again with the same command for sharper pictures.

## Lyna

Lyna is the baby cousin, about 1 and a half: two pigtails with coral bows,
a pink romper with stars, pink sneakers. Her sheet (`art/sheets/lyna.jpg`,
from Nouredine, 2026-12-31) has 4 turnaround views, 7 expressions and 7
poses. Cut it again with:

    python3 tools/art/cut_sheet.py lyna lyna_mirrored
    python3 tools/art/make_avatar.py lyna "#FFD9E3"

`turnaround_side_left` and `turnaround_three_quarter_right` are mirrored.
Pictures she does not have (thinking, reading, ...) fall back to the closest
one, listed in `standIns` in `lib/characters/cousins.dart`. She stands at 80%
of the other cousins' height.

Licence: CC BY-SA 4.0, like all content in this repository.
