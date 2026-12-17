# Voice clips

Recorded voice goes here, one folder per language. Until a clip exists, the app
falls back to the device's own text-to-speech voice (prototype only).

```
assets/audio/<lang>/ui/<arbKey>.mp3                     e.g. en/ui/praiseGreat.mp3
assets/audio/<lang>/letter_sounds/<itemId>_sound.mp3    e.g. ar/letter_sounds/ba_sound.mp3
assets/audio/<lang>/letter_sounds/<itemId>_word.mp3     e.g. fr/letter_sounds/l_word.mp3
```

For a string with a placeholder (such as `letterSoundsInstruction`), record only
the fixed part; the app plays the letter sound clip right after it.

Clips are content (CC BY-SA 4.0) and must be recorded by native speakers.

**Draft English clips (Dec 2026):** the files in `en/` were generated with
ElevenLabs text-to-speech (voice "Teddy Twinkle", model eleven_v4) from the
unreviewed scripts, as placeholders. They were made on a free ElevenLabs plan,
which requires attribution ("Voice by ElevenLabs") and allows non-commercial use
only, so they are not CC BY-SA. Replace them with reviewed recordings, or
regenerate on a paid plan, before any release. Arabic and French are not done yet.

# Sound effects and music

`sfx/` and `music/` are made by `tools/audio/make_sounds.py` from plain sine
waves and noise (no samples), so they are original and CC BY-SA 4.0. Re-run the
script to change them. `music/island_breeze.mp3` is a placeholder loop until the
composer's songs arrive; it plays quietly on the world map only. Parents can
turn effects and music off in the parent area.

## Adding a new audio folder

Flutter bundles only the files directly inside a folder listed in
`pubspec.yaml`, not its subfolders. When you add a folder here, add a line for
it under `flutter: assets:`. `test/assets_test.dart` fails if you forget.

Quran recitation goes in `assets/audio/quran/warsh/` (default) and, later,
`assets/audio/quran/hafs/`.
