#!/usr/bin/env python3
"""Make gentle variants of the sounds children hear most often.

Resamples a shipped effect up or down a little, so a right answer or a giggle
does not sound identical every time. Run from the repository root, after
import_sounds.py:

    python3 -I tools/audio/make_variants.py

Needs numpy. Writes assets/audio/sfx/<name>_<n>.wav.
"""

import wave

import numpy as np

SFX_DIR = "assets/audio/sfx"

# name -> semitones for variants 2, 3, ... (the original is variant 1)
VARIANTS = {"correct": [2, 4], "giggle": [1.5, -1.5]}

for name, shifts in VARIANTS.items():
    with wave.open(f"{SFX_DIR}/{name}.wav", "rb") as w:
        params = w.getparams()
        x = np.frombuffer(w.readframes(w.getnframes()), "<i2").astype(float)
    for n, semitones in enumerate(shifts, start=2):
        at = np.arange(0, len(x) - 1, 2 ** (semitones / 12))
        y = np.interp(at, np.arange(len(x)), x).round().astype("<i2")
        with wave.open(f"{SFX_DIR}/{name}_{n}.wav", "wb") as w:
            w.setparams(params)
            w.writeframes(y.tobytes())
        print(f"{name}_{n}.wav {len(y) / params.framerate:.2f}s")
