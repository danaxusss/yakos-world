#!/usr/bin/env python3
"""Fetch and trim the third-party sound effects and animal sounds.

Every file here is CC0 (public domain), so it can ship with the app. The list
of sources, with links, is also in assets/content/credits/credits.json, which
the parent area's Credits page shows. Run from the repository root:

    python3 -I tools/audio/import_sounds.py

Needs numpy and ffmpeg, and network access to opengameart.org and
bigsoundbank.com. Downloads go to a temporary folder. Writes
assets/audio/sfx/<name>.wav (22.05 kHz mono, like the synthesised ones) and
assets/audio/animals/<id>.mp3.

For each sound the script keeps the loudest `seconds` of the recording, fades
the ends and sets the peak level, so short game sounds stay short.
"""

import os
import subprocess
import tempfile
import urllib.request
import zipfile

import numpy as np

RATE = 22050
OGA = "https://opengameart.org/sites/default/files/"
BSB = "https://bigsoundbank.com/UPLOAD/mp3/"

# Kenney packs on OpenGameArt (CC0): zip name -> page.
KENNEY = {
    "kenney_interfaceSounds.zip": "https://opengameart.org/content/interface-sounds",
    "jingleSounds_Kenney.zip": "https://opengameart.org/content/85-short-music-jingles",
    "kenney_casino-audio.zip": "https://opengameart.org/content/54-casino-sound-effects-cards-dice-chips",
}

# name -> (source, max seconds, peak level 0..1)
# source is "zip:<zip>:<file name inside>" or "bsb:<sound number>".
SFX = {
    "tap": ("zip:kenney_interfaceSounds.zip:drop_002.ogg", 0.4, 0.5),
    "correct": ("zip:kenney_interfaceSounds.zip:confirmation_004.ogg", 1.0, 0.6),
    # Soft falling tone, never a buzzer.
    "try_again": ("zip:kenney_interfaceSounds.zip:question_001.ogg", 1.0, 0.45),
    "celebrate": ("zip:jingleSounds_Kenney.zip:jingles_STEEL02.ogg", 2.0, 0.6),
    "star": ("zip:kenney_interfaceSounds.zip:confirmation_002.ogg", 1.0, 0.55),
    "flip": ("zip:kenney_casino-audio.zip:card-place-1.ogg", 0.6, 0.6),
    # A real toddler laughing (BigSoundBank #1420).
    "giggle": ("bsb:1420", 1.8, 0.5),
    "whoosh": ("bsb:1795", 1.0, 0.45),
}

# Animal id (assets/content/zoo/animal_sounds.json) -> source.
ANIMALS = {
    "cow": ("bsb:2384", 3.0, 0.8),
    "sheep": ("bsb:2343", 2.0, 0.8),
    "cat": ("bsb:1891", 2.0, 0.8),
    "dog": ("bsb:2955", 2.5, 0.8),
    "rooster": ("bsb:0440", 3.0, 0.75),
    "duck": ("bsb:0276", 2.5, 0.8),
    "frog": ("bsb:0819", 2.5, 0.8),
    "bee": ("bsb:1000", 3.0, 0.8),
    "owl": ("bsb:3459", 2.0, 0.8),
    # lion: no CC0 lion roar found yet; the voice says "Roar" instead.
}


def fetch(url, path):
    if not os.path.exists(path):
        urllib.request.urlretrieve(url, path)
    return path


def source_file(source, tmp):
    kind, _, rest = source.partition(":")
    if kind == "bsb":
        return fetch(f"{BSB}{rest}.mp3", os.path.join(tmp, f"bsb_{rest}.mp3"))
    zip_name, _, member = rest.partition(":")
    zip_path = fetch(OGA + zip_name, os.path.join(tmp, zip_name))
    with zipfile.ZipFile(zip_path) as z:
        for info in z.infolist():
            if info.filename.rsplit("/", 1)[-1] == member:
                out = os.path.join(tmp, member)
                with open(out, "wb") as f:
                    f.write(z.read(info))
                return out
    raise FileNotFoundError(f"{member} not in {zip_name}")


def decode(path):
    raw = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", path, "-ac", "1", "-ar", str(RATE),
         "-f", "s16le", "-"],
        check=True, capture_output=True,
    ).stdout
    return np.frombuffer(raw, np.int16).astype(np.float64) / 32768


def shape(x, seconds, peak):
    """Keep the loudest window, trim silence, fade the ends, set the peak."""
    n = int(seconds * RATE)
    if len(x) > n:
        energy = np.convolve(x ** 2, np.ones(n), mode="valid")
        start = int(energy.argmax())
        x = x[start:start + n]
    loud = np.where(np.abs(x) > 0.02 * np.abs(x).max())[0]
    x = x[max(loud[0] - 200, 0):loud[-1] + 400]
    fade = min(int(0.03 * RATE), len(x) // 4)
    if fade:
        ramp = np.linspace(0, 1, fade)
        x[:fade] *= ramp
        x[-fade:] *= ramp[::-1]
    return x * (peak / np.abs(x).max())


def encode(x, path):
    pcm = (np.clip(x, -1, 1) * 32767).astype(np.int16).tobytes()
    args = ["ffmpeg", "-y", "-v", "error", "-f", "s16le", "-ar", str(RATE),
            "-ac", "1", "-i", "-"]
    if path.endswith(".mp3"):
        args += ["-ar", "44100", "-codec:a", "libmp3lame", "-b:a", "96k"]
    subprocess.run(args + [path], input=pcm, check=True)


def main():
    os.makedirs("assets/audio/sfx", exist_ok=True)
    os.makedirs("assets/audio/animals", exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        jobs = [(f"assets/audio/sfx/{k}.wav", v) for k, v in SFX.items()]
        jobs += [(f"assets/audio/animals/{k}.mp3", v) for k, v in ANIMALS.items()]
        for out, (source, seconds, peak) in jobs:
            x = shape(decode(source_file(source, tmp)), seconds, peak)
            encode(x, out)
            print(f"{out}: {len(x) / RATE:.2f} s from {source}")


if __name__ == "__main__":
    main()
