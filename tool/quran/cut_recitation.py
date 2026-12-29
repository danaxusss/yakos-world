#!/usr/bin/env python3
"""Cuts the kids' repeat-after-me recordings into Noor Garden's ayah clips.

    python3 tool/quran/cut_recitation.py <dir with fatiha.mp3, ikhlas.mp3, falaq.mp3, nas.mp3>

In each recording a reciter says a line and a child says it back. Every line
becomes two clips in assets/audio/quran/warsh/: SSSAAA.mp3 (reciter) and
SSSAAA_echo.mp3 (child). Line 000 is the basmala. The recitation itself is
never changed: clips are only cut in the pauses and set to an even loudness.
Needs ffmpeg and numpy. Run from the repository root.
"""

import os
import subprocess
import sys

import numpy as np

RATE = 44100
OUT = "assets/audio/quran/warsh"

# Seconds where each clip starts: reciter, child, reciter, child... beginning
# with the basmala; the last number is the end of the last clip.
CUTS = {
    ("fatiha", 1): [13.62, 20.81, 27.52, 34.09, 40.62, 47.07, 52.74, 57.71,
                    63.48, 71.70, 78.65, 84.63, 90.79, 96.12, 102.56, 113.01, 124.06],
    ("ikhlas", 112): [11.81, 17.37, 22.97, 26.01, 28.98, 31.46, 34.30, 37.63,
                      41.02, 45.41, 50.10],
    ("falaq", 113): [15.40, 21.37, 27.19, 31.34, 35.64, 39.40, 43.70, 49.17,
                     54.61, 61.10, 68.16, 74.22, 80.15],
    ("nas", 114): [12.85, 18.28, 24.26, 29.65, 35.90, 40.29, 44.05, 47.97,
                   52.28, 58.85, 65.78, 72.62, 79.55, 84.50, 89.60],
}


def decode(path):
    raw = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", path, "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"],
        check=True, capture_output=True,
    ).stdout
    return np.frombuffer(raw, dtype=np.float32)


def level(x):
    """Even loudness (-20 dB, like the other clips) and soft edges."""
    hop = RATE // 50
    n = len(x) // hop
    e = np.sqrt(np.mean(x[: n * hop].reshape(n, hop) ** 2, axis=1))
    e = e[e > e.max() * 0.1]
    x = x * min(0.1 / np.sqrt(np.mean(e**2)), 0.89 / np.abs(x).max())
    a, b = int(0.01 * RATE), int(0.08 * RATE)
    x[:a] *= np.linspace(0, 1, a)
    x[-b:] *= np.linspace(1, 0, b)
    return x


def main():
    for (name, surah), cuts in CUTS.items():
        x = decode(os.path.join(sys.argv[1], f"{name}.mp3"))
        for i, (a, b) in enumerate(zip(cuts, cuts[1:])):
            clip = level(x[int(a * RATE) : int(b * RATE)].copy())
            path = f"{OUT}/{surah:03d}{i // 2:03d}{'_echo' if i % 2 else ''}.mp3"
            subprocess.run(
                ["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "1",
                 "-i", "-", "-b:a", "96k", path],
                input=clip.astype(np.float32).tobytes(), check=True,
            )


if __name__ == "__main__":
    main()
