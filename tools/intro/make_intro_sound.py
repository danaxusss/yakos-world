#!/usr/bin/env python3
"""Synthesise the jingle of the logo intro (assets/audio/sfx/intro.wav).

Made of sine waves and noise only, like tools/audio/make_sounds.py, and timed
to lib/intro/logo_stage.dart. Run from the repository root:

    python3 tools/intro/make_intro_sound.py
"""

import os
import sys

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "audio"))
from make_sounds import (  # noqa: E402
    RATE,
    SFX_DIR,
    bell,
    env,
    finish,
    marimba,
    note,
    place,
    t_axis,
    write_wav,
)


def slide(f0, f1, seconds, decay):
    """A springy tone that slides from f0 to f1."""
    t = t_axis(seconds)
    f = f0 + (f1 - f0) * (t / seconds) ** 0.6
    return np.sin(2 * np.pi * np.cumsum(f) / RATE) * env(t, decay=decay)


def whoosh(seconds):
    t = t_axis(seconds)
    noise = np.random.default_rng(4).normal(size=len(t))
    noise = np.convolve(noise, np.ones(14) / 14, "same")
    return noise * np.sin(np.pi * t / seconds) ** 2


def main():
    track = np.zeros(int(RATE * 4.2))
    # The Earth bounces, then flies to its place.
    place(track, 0.5 * slide(260, 520, 0.22, 0.12), 0.0)
    place(track, 0.35 * whoosh(0.45), 0.4)
    # One note per letter, going up (letterStart in logo_stage.dart).
    scale = ["C5", "D5", "E5", "G5", "A5", "C6", "D6", "E6", "G6", "A6"]
    for i, name in enumerate(scale):
        place(track, 0.55 * marimba(note(name), 0.5, 0.18), 0.86 + i * 0.09)
    # Yako jumps out: up-slide, then a happy chord with sparkles.
    place(track, 0.45 * slide(330, 990, 0.3, 0.2), 1.75)
    for name in ["C4", "G4", "C5", "E5", "G5"]:
        place(track, 0.42 * marimba(note(name), 1.9, 0.75), 2.05)
    for i, name in enumerate(["C6", "E6", "G6", "C7", "E7"]):
        place(track, 0.16 * bell(note(name), 1.2, 0.35), 2.1 + i * 0.07)
    # The Arabic ribbon unrolls.
    place(track, 0.2 * whoosh(0.35), 2.2)
    for name in ["F4", "A4", "C5"]:
        place(track, 0.22 * marimba(note(name), 1.2, 0.5), 2.55)
    for name in ["C4", "E4", "G4", "C5"]:
        place(track, 0.26 * marimba(note(name), 1.3, 0.6), 2.85)
    write_wav(f"{SFX_DIR}/intro.wav", finish(track, 0.75))


if __name__ == "__main__":
    main()
