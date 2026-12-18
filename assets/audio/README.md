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
```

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
placeholders. Voices: English "Teddy Twinkle", Arabic "Haris Al Asrar", French
"Liloule". They were made on a free ElevenLabs plan, which requires attribution
("Voice by ElevenLabs") and allows non-commercial use only, so they are not
CC BY-SA. Replace them with reviewed recordings, or regenerate on a paid plan,
before any release. Parent-area lines are not recorded yet (device voice is used).

**Free fill-ins (Dec 2026):** French clips ElevenLabs could not make were filled
by `tools/audio/fill_free.py` at no cost. `CREDITS.csv` lists each one and its
source. Animal words come from the GCompris voice recordings (KDE, GPL-3.0 or
later). The rest are read by the free Piper text-to-speech tool with the `fr_FR-siwis`
voice, trained on the SIWIS dataset (CC BY 4.0). Run the script again after
adding new lines: `python3 tools/audio/clip_list.py fr --missing`, then
`python3 -I tools/audio/fill_free.py fr`.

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
