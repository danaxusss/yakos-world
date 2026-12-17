# Voice clips

Recorded voice goes here, one folder per language. Until a clip exists, the app
falls back to the device's own text-to-speech voice (prototype only).

```
assets/audio/<lang>/ui/<arbKey>.mp3                     e.g. en/ui/praiseGreat.mp3
assets/audio/<lang>/letter_sounds/<itemId>_sound.mp3    e.g. ar/letter_sounds/ba_sound.mp3
assets/audio/<lang>/letter_sounds/<itemId>_word.mp3     e.g. fr/letter_sounds/l_word.mp3
assets/audio/quran/warsh/<sss><aaa>.mp3                   e.g. quran/warsh/112001.mp3 (surah 112, ayah 1)
```

Quran recitation is recorded by a qualified qari (Warsh 'an Nafi' by default)
and is never replaced by text-to-speech: until a clip exists the ayah is only
highlighted.

For a string with a placeholder (such as `letterSoundsInstruction`), record only
the fixed part; the app plays the letter sound clip right after it.

Clips are content (CC BY-SA 4.0) and must be recorded by native speakers.
