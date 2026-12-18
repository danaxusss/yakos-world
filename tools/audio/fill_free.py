#!/usr/bin/env python3
"""Fill missing voice clips from free, openly licensed sources.

Run from the repository root, after clip_list.py has written its CSV:

    python3 tools/audio/clip_list.py fr --missing
    python3 -I tools/audio/fill_free.py fr

For every clip still missing it tries, in order:

1. GCompris voices (GPL-3.0-or-later, human recordings): single words such as
   animal names, from invent.kde.org/education/gcompris-data, voices/<lang>/words.
2. Piper text-to-speech (free, offline) with a voice trained on an openly licensed
   dataset (see VOICES). This runs offline and costs nothing.

Needs ffmpeg and `pip install piper-tts`. The Piper voice model is downloaded
once into build/piper/. Each clip it makes is listed in assets/audio/CREDITS.csv
with its source and licence, so it can be swapped for a reviewed recording later.
"""

import argparse
import csv
import os
import subprocess
import sys
import tempfile
import urllib.request
import wave

GCOMPRIS = "https://invent.kde.org/education/gcompris-data/-/raw/master/voices/{lang}/words/{word}.ogg"
GCOMPRIS_LANG = {"en": "en_US", "fr": "fr", "ar": None}
GCOMPRIS_FOLDERS = {"animals"}  # clip folders whose item id is a GCompris word

PIPER = "https://huggingface.co/rhasspy/piper-voices/resolve/main/{path}/{name}{ext}"
# Only voices whose training data allows reuse with attribution.
VOICES = {
    "fr": (
        "fr/fr_FR/siwis/medium",
        "fr_FR-siwis-medium",
        "Piper TTS, voice fr_FR-siwis (SIWIS dataset, CC BY 4.0)",
    ),
}
# Names the voice reads wrongly, spelled the way it should say them.
SPOKEN = {"fr": {"Jawhar": "Jaouhar"}}
CREDITS = "assets/audio/CREDITS.csv"
PIPER_DIR = "build/piper"


def missing_clips(lang):
    path = f"build/audio/{lang}_clips.csv"
    if not os.path.exists(path):
        sys.exit(f"{path} not found: run tools/audio/clip_list.py {lang} first")
    with open(path, encoding="utf-8") as f:
        return [r for r in csv.DictReader(f) if not os.path.exists(r["file"])]


def to_mp3(src, dest):
    """Trim silence, even out loudness and save like the other clips."""
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    trim = "silenceremove=start_periods=1:start_threshold=-45dB"
    subprocess.run(
        ["ffmpeg", "-loglevel", "error", "-y", "-i", src, "-af",
         f"{trim},areverse,{trim},areverse,apad=pad_dur=0.15,loudnorm=I=-18:TP=-2",
         "-ar", "44100", "-ac", "1", "-b:a", "64k", dest],
        check=True,
    )


def from_gcompris(lang, row, tmp):
    folder, item = row["file"].split("/")[-2], os.path.basename(row["file"])[:-4]
    glang = GCOMPRIS_LANG.get(lang)
    if not glang or folder not in GCOMPRIS_FOLDERS:
        return None
    src = os.path.join(tmp, f"{item}.ogg")
    try:
        urllib.request.urlretrieve(GCOMPRIS.format(lang=glang, word=item), src)
    except OSError:
        return None
    to_mp3(src, row["file"])
    return "GCompris voices (KDE), GPL-3.0-or-later"


def piper_voice(lang):
    if lang not in VOICES:
        return None, None
    path, name, credit = VOICES[lang]
    os.makedirs(PIPER_DIR, exist_ok=True)
    for ext in (".onnx", ".onnx.json"):
        dest = os.path.join(PIPER_DIR, name + ext)
        if not os.path.exists(dest):
            print(f"downloading {name}{ext}")
            urllib.request.urlretrieve(PIPER.format(path=path, name=name, ext=ext), dest)
    from piper import PiperVoice, SynthesisConfig

    voice = PiperVoice.load(os.path.join(PIPER_DIR, name + ".onnx"))
    # A little slower than default: easier for young children to follow.
    return (voice, SynthesisConfig(length_scale=1.1)), credit


def from_piper(lang, voice, row, tmp):
    model, config = voice
    text = row["text"].replace("…", ".")
    for name, spoken in SPOKEN.get(lang, {}).items():
        text = text.replace(name, spoken)
    src = os.path.join(tmp, "piper.wav")
    with wave.open(src, "wb") as w:
        model.synthesize_wav(text, w, syn_config=config)
    to_mp3(src, row["file"])


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("lang")
    args = parser.parse_args()

    rows = missing_clips(args.lang)
    voice, credit = piper_voice(args.lang)
    made = []
    with tempfile.TemporaryDirectory() as tmp:
        for row in rows:
            source = from_gcompris(args.lang, row, tmp)
            if not source and voice:
                from_piper(args.lang, voice, row, tmp)
                source = credit
            if source:
                made.append([row["file"], row["text"], source])
                print(f"{source.split(',')[0]:<20} {row['file']}")
            else:
                print(f"no free source        {row['file']}")

    old = []
    if os.path.exists(CREDITS):
        with open(CREDITS, encoding="utf-8") as f:
            old = [r for r in csv.reader(f)][1:]
    done = {m[0] for m in made}
    rows = sorted([r for r in old if r[0] not in done] + made)
    with open(CREDITS, "w", encoding="utf-8", newline="") as f:
        out = csv.writer(f)
        out.writerow(["file", "text", "source"])
        out.writerows(rows)
    print(f"{len(made)} of {len(rows)} missing clips filled; credits in {CREDITS}")


if __name__ == "__main__":
    main()
