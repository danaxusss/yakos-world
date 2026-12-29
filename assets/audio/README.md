# Voice clips

Recorded voice goes here, one folder per language. Until a clip exists, the app
falls back to the device's own text-to-speech voice (prototype only).

```
assets/audio/<lang>/ui/<arbKey>.mp3                     e.g. en/ui/praiseGreat.mp3
assets/audio/<lang>/letter_sounds/<itemId>_sound.mp3    e.g. ar/letter_sounds/ba_sound.mp3
assets/audio/<lang>/letter_sounds/<itemId>_word.mp3     e.g. fr/letter_sounds/l_word.mp3
assets/audio/<lang>/sequence/<packId>_<stepId>.mp3        e.g. en/sequence/wudu_hands.mp3
assets/audio/ar/dua/<duaId>.mp3                          e.g. ar/dua/eating.mp3 (the du'a itself)
assets/audio/<lang>/dua/<duaId>_scene.mp3                e.g. fr/dua/sleeping_scene.mp3
assets/audio/<lang>/kind/<storyId>.mp3 and <storyId>_<picture>.mp3
assets/audio/quran/warsh/<sss><aaa>.mp3                   e.g. quran/warsh/112001.mp3 (surah 112, ayah 1)
assets/audio/quran/warsh/<sss><aaa>_echo.mp3              optional: a child repeating that ayah, played right after it
```

The clips of surahs 001, 112, 113 and 114 are cut from kids' repeat-after-me
recordings by `tool/quran/cut_recitation.py`: a reciter, then a child (`_echo`);
ayah 000 is the basmala. Permission to share them has been requested from their
owner and is not confirmed yet, so they are **not** under CC BY-SA. Their riwaya
is not confirmed either; the text on screen is Warsh.

Quran recitation is recorded by a qualified qari (Warsh 'an Nafi' by default)
and is never replaced by text-to-speech: until a clip exists the ayah is only
highlighted.

To hear the read-along before the qari's recording exists, run
`python3 -I tool/quran/fetch_recitation.py`. It downloads a public Warsh
recitation (EveryAyah, Ibrahim Al-Dosary) onto your machine only; those files
are git-ignored because no licence lets us redistribute them yet.

For a string with a placeholder (such as `letterSoundsInstruction`), record only
the fixed part; the app plays the letter sound clip right after it.

Clips are content (CC BY-SA 4.0) and must be recorded by native speakers.

**Draft clips (Dec 2026):** the files in `en/`, `ar/` and `fr/` were generated
with ElevenLabs text-to-speech (model eleven_v4) from the unreviewed scripts, as
placeholders ("Voice by ElevenLabs", not CC BY-SA). Voices: English "Teddy
Twinkle", Arabic "Haris Al Asrar", French "Liloule". The clips listed in
`PAID_PLAN_CLIPS.txt` were made on a paid plan. All others were made on a free
plan, which allows non-commercial use only: replace or regenerate them before
any commercial release.

**Adding clips:** `python3 tools/audio/clip_list.py <lang> --missing` lists what
is missing. Read about 25 lines per take, one clip per line, then cut the takes
with `python3 tools/audio/cut_elevenlabs.py`. Without credits,
`python3 -I tools/audio/fill_free.py <lang>` fills gaps with free voices and
lists them in `CREDITS.csv`, which then need a credit in `NOTICE` and
`credits.json`.

**Letter sounds:** never record a sound from a spelling such as "sss" or "fff":
the voice reads it as letter names ("S S S"). Give it the sound in IPA between
slashes (for example `/s/` or `/ʃɪ/`), keep one sound per clip, and check it with
a phoneme recogniser. The clips in `en/tracing/<letter>` and `ar/tracing/<letter>`
are copies of `letter_sounds/<letter>_sound`, `ar/harakat/<letter>_a_sound` too,
and `en/blending/<word>_sound` is joined from them: change them together.
`en/letter_match/` holds the letter **names** ("ess"), not the sounds.

# Sound effects and music

`sfx/` (taps, right answer, try again, celebrate, star, giggle, whoosh, card
flip) and `animals/` (real animal sounds for the zoo game) are CC0 recordings by
Kenney and BigSoundBank, fetched and trimmed by `tools/audio/import_sounds.py`.
Every file there must be listed in `assets/content/credits/credits.json`
(`test/credits_test.dart` checks), which the parent area's Credits page shows.
`tools/audio/make_sounds.py --sfx` can still write the older synthesised effects.

`music/island_breeze.mp3` is made by `tools/audio/make_sounds.py` from plain sine
waves (CC BY-SA 4.0), no longer played: the world map now loops `music/good_morning.mp3` (CC0). Parents can turn effects and music off in
the parent area.

# Openly licensed songs and music

`songs/` (the Song box on Music Studio) and `music/good_morning.mp3` come from
other authors under public domain, CC0, CC BY or CC BY-SA licences. Each
file's author, licence, source and download link is in
`assets/content/credits/credits.json` (`test/credits_test.dart` checks).
`python3 -I tools/audio/import_open_audio.py` downloads and converts them
again. Never add NC or ND material. Songs are listed in
`assets/content/music/song_box.json`.

## Adding a new audio folder

Flutter bundles only the files directly inside a folder listed in
`pubspec.yaml`, not its subfolders. When you add a folder here, add a line for
it under `flutter: assets:`. `test/assets_test.dart` fails if you forget.

Quran recitation goes in `assets/audio/quran/warsh/` (default) and, later,
`assets/audio/quran/hafs/`.
