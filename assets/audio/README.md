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
