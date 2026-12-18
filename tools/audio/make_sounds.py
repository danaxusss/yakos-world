#!/usr/bin/env python3
"""Synthesise Yako's World sound effects and the placeholder music loop.

Every sound is made from sine waves and noise in this script, so they are
original works with no third-party samples. Run from the repository root:

    python3 tools/audio/make_sounds.py          # music only
    python3 tools/audio/make_sounds.py --sfx    # also the synthesised effects

Needs numpy, and ffmpeg for the music (MP3). Writes to assets/audio/sfx/ and
assets/audio/music/. Content licence: CC BY-SA 4.0 (see LICENSE-CONTENT.md).
"""

import os
import subprocess
import sys
import wave

import numpy as np

RATE = 22050
SFX_DIR = "assets/audio/sfx"
MUSIC_DIR = "assets/audio/music"


def note(name):
    """Frequency of a note such as 'C5' or 'F#4'."""
    names = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
    semis = names[name[0]]
    rest = name[1:]
    if rest.startswith("#"):
        semis += 1
        rest = rest[1:]
    octave = int(rest)
    midi = 12 * (octave + 1) + semis
    return 440.0 * 2 ** ((midi - 69) / 12)


def t_axis(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def env(t, attack=0.005, decay=0.3):
    """Quick attack, exponential decay."""
    a = np.clip(t / attack, 0, 1)
    return a * np.exp(-t / decay)


def marimba(freq, seconds, decay=0.25, bright=0.35):
    t = t_axis(seconds)
    tone = np.sin(2 * np.pi * freq * t) + bright * np.sin(
        2 * np.pi * freq * 4 * t
    ) * np.exp(-t / 0.04)
    return tone * env(t, decay=decay)


def bell(freq, seconds, decay=0.5):
    t = t_axis(seconds)
    partials = [(1, 1.0), (2.76, 0.4), (5.4, 0.2)]
    tone = sum(a * np.sin(2 * np.pi * freq * m * t) for m, a in partials)
    return tone * env(t, decay=decay) / 1.6


def place(track, sound, at):
    start = int(at * RATE)
    end = min(len(track), start + len(sound))
    track[start:end] += sound[: end - start]


def finish(signal, peak=0.8):
    # Fade the last 10 ms so nothing clicks.
    fade = min(len(signal), int(0.01 * RATE))
    signal[-fade:] *= np.linspace(1, 0, fade)
    return signal / max(1e-9, np.abs(signal).max()) * peak


def write_wav(path, signal):
    data = (np.clip(signal, -1, 1) * 32767).astype("<i2")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(data.tobytes())


def pop():
    t = t_axis(0.09)
    freq = 380 + 600 * np.exp(-t / 0.015)
    phase = 2 * np.pi * np.cumsum(freq) / RATE
    return finish(np.sin(phase) * env(t, 0.002, 0.03), 0.6)


def correct():
    s = np.zeros(int(RATE * 0.55))
    place(s, marimba(note("C6"), 0.4), 0)
    place(s, marimba(note("G6"), 0.45), 0.11)
    return finish(s, 0.7)


def try_again():
    # Soft and friendly, never a buzzer: two gentle low notes.
    s = np.zeros(int(RATE * 0.5))
    place(s, marimba(note("E5"), 0.3, decay=0.15, bright=0.1), 0)
    place(s, marimba(note("C5"), 0.35, decay=0.18, bright=0.1), 0.13)
    return finish(s, 0.45)


def celebrate():
    s = np.zeros(int(RATE * 1.3))
    for i, n in enumerate(["C5", "E5", "G5", "C6"]):
        place(s, marimba(note(n), 0.5), i * 0.09)
    place(s, bell(note("E6"), 0.9), 0.36)
    place(s, bell(note("G6"), 0.9) * 0.7, 0.42)
    place(s, sparkle(0.6) * 0.5, 0.4)
    return finish(s, 0.8)


def sparkle(seconds=0.5):
    rng = np.random.default_rng(7)
    s = np.zeros(int(RATE * seconds))
    for i in range(8):
        freq = note("C7") * 2 ** (rng.integers(0, 12) / 12)
        place(s, bell(freq, 0.25, decay=0.08) * 0.5, i * seconds / 10)
    return s


def star():
    s = np.zeros(int(RATE * 0.7))
    for i, n in enumerate(["G6", "C7", "E7"]):
        place(s, bell(note(n), 0.5, decay=0.2), i * 0.06)
    place(s, sparkle(0.6) * 0.6, 0.05)
    return finish(s, 0.6)


def giggle():
    s = np.zeros(int(RATE * 0.4))
    for i, n in enumerate(["A5", "C#6", "E6"]):
        t = t_axis(0.09)
        f = note(n) * (1 + 0.04 * np.sin(2 * np.pi * 30 * t))
        blip = np.sin(2 * np.pi * np.cumsum(f) / RATE) * env(t, 0.004, 0.04)
        place(s, blip, i * 0.1)
    return finish(s, 0.5)


def whoosh():
    rng = np.random.default_rng(3)
    t = t_axis(0.45)
    noise = rng.standard_normal(len(t))
    # A moving one-pole low-pass makes the air sweep up then down.
    cutoff = 0.05 + 0.25 * np.sin(np.pi * t / t[-1])
    out = np.zeros_like(noise)
    y = 0.0
    for i, x in enumerate(noise):
        y += cutoff[i] * (x - y)
        out[i] = y
    return finish(out * np.sin(np.pi * t / t[-1]) ** 2, 0.35)


def flip():
    t = t_axis(0.07)
    freq = 1200 - 6000 * t
    phase = 2 * np.pi * np.cumsum(freq) / RATE
    return finish(np.sin(phase) * env(t, 0.001, 0.015), 0.4)


SFX = {
    "tap": pop,
    "correct": correct,
    "try_again": try_again,
    "celebrate": celebrate,
    "star": star,
    "giggle": giggle,
    "whoosh": whoosh,
    "flip": flip,
}


def island_breeze():
    """A calm 16-bar marimba loop in C major pentatonic, 92 bpm."""
    bpm = 92
    beat = 60 / bpm
    bars = 16
    length = int(RATE * beat * 4 * bars)
    s = np.zeros(length + RATE * 2)  # Room for tails, folded back below.
    chords = [
        ["C3", "G3"], ["A2", "E3"], ["F2", "C3"], ["G2", "D3"],
    ]
    melody = [
        "E5 G5 A5 G5", "E5 D5 C5 -", "D5 E5 G5 E5", "D5 - C5 -",
        "C5 D5 E5 G5", "A5 G5 E5 -", "G5 E5 D5 C5", "D5 - - -",
    ]
    for bar in range(bars):
        start = bar * 4 * beat
        for n in chords[bar % 4]:
            place(s, marimba(note(n), beat * 4, decay=1.2, bright=0.05) * 0.5, start)
            place(s, marimba(note(n), beat * 2, decay=0.6, bright=0.05) * 0.3,
                  start + 2 * beat)
        for i, n in enumerate(melody[bar % 8].split()):
            if n != "-":
                place(s, marimba(note(n), beat * 2, decay=0.45) * 0.45,
                      start + i * beat)
        if bar % 4 == 3:
            place(s, bell(note("C7"), 1.5, decay=0.4) * 0.12, start + 3 * beat)
    # Fold the tails into the start so the loop is seamless.
    loop = s[:length].copy()
    loop[: len(s) - length] += s[length:]
    return loop / np.abs(loop).max() * 0.6


def main():
    os.makedirs(MUSIC_DIR, exist_ok=True)
    # The shipped effects now come from CC0 recordings
    # (tools/audio/import_sounds.py). Pass --sfx to write these synthesised
    # ones over them instead.
    if "--sfx" in sys.argv:
        os.makedirs(SFX_DIR, exist_ok=True)
        for name, make in SFX.items():
            write_wav(f"{SFX_DIR}/{name}.wav", make())
    tmp = f"{MUSIC_DIR}/island_breeze.wav"
    write_wav(tmp, island_breeze())
    subprocess.run(
        ["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-codec:a",
         "libmp3lame", "-b:a", "64k", f"{MUSIC_DIR}/island_breeze.mp3"],
        check=True,
    )
    os.remove(tmp)


if __name__ == "__main__":
    main()
