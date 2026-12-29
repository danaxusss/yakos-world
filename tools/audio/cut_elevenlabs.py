#!/usr/bin/env python3
"""Cut ElevenLabs takes that hold one clip per line into the app's clip files.

    python3 tools/audio/cut_elevenlabs.py <batches dir> <status.json>...

<batches dir> has <lang>.json: a list of batches, each a list of
{"text": ..., "files": [asset paths]} in the order the lines were read.
Each status.json is the saved answer of ElevenLabs' creative_get_flow_run_status,
which holds the audio link, the prompt and the word timings of every take.

Each take is split at the quietest moment between two lines, trimmed, set to
the same loudness as the other clips and saved as mono 64 kb/s mp3.
Needs ffmpeg and numpy. Run from the repository root.
"""

import json
import os
import re
import subprocess
import sys
import urllib.request

import numpy as np

RATE = 44100
TARGET_DB = -20.0  # loudness of the spoken part, close to the older clips
VOICES = {
    "XjGYkUkzth8BPs29fmcV": "en",
    "PFYfzIKNxGojOQPwfSdN": "ar",
    "B7fiLqn1fkwb8VKxZsLm": "fr",
}


def decode(path):
    raw = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", path, "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"],
        check=True, capture_output=True,
    ).stdout
    return np.frombuffer(raw, dtype=np.float32)


def frames(x, hop):
    n = len(x) // hop
    return np.sqrt(np.mean(x[: n * hop].reshape(n, hop) ** 2, axis=1) + 1e-12)


def quietest(x, a, b):
    """The middle of the quietest 40 ms between a and b seconds."""
    hop = RATE // 100
    i = max(0, int(a * 100))
    e = frames(x[i * hop : int(b * RATE)], hop)
    if len(e) < 5:
        return (a + b) / 2
    smooth = np.convolve(e, np.ones(4) / 4, mode="valid")
    return (i + int(np.argmin(smooth)) + 2) / 100


def split_point(x, last, following):
    """Where to cut between two words; looks wider when the timings are off."""
    cut = quietest(x, last["end"] - 0.12, following["start"] + 0.12)
    if noise(x, cut) > 0.006:
        a = (last["start"] + last["end"]) / 2
        b = (following["start"] + following["end"]) / 2
        wide = quietest(x, a, b)
        if noise(x, wide) < noise(x, cut):
            cut = wide
    if noise(x, cut) > 0.006:
        print(f"check the cut between {last['text']!r} and {following['text']!r}")
    return cut


def silences(x, lines):
    """Cuts from the longest pauses, for takes of short lines only.

    ElevenLabs' word timings can drift by a second in fast lists of single
    words. When no line has a pause inside it, the longest silences are the
    line breaks. Returns None when that is not clear-cut.
    """
    if any(re.search(r"[.!?,:…،؟]\s", line) for line in lines):
        return None
    quiet, runs, start = frames(x, RATE // 100) < 0.004, [], None
    for i, q in enumerate(quiet):
        if q and start is None:
            start = i
        elif not q and start is not None:
            if start > 0:
                runs.append((i - start, (i + start) / 200))
            start = None
    runs.sort(reverse=True)
    n = len(lines) - 1
    if len(runs) < n or (len(runs) > n and runs[n - 1][0] < runs[n][0] * 1.3):
        return None
    return sorted(at for _, at in runs[:n])


def noise(x, at):
    return float(np.abs(x[max(0, int((at - 0.02) * RATE)) : int((at + 0.02) * RATE)]).mean())


def trim(x):
    hop = RATE // 100
    e = frames(x, hop)
    loud = np.where(e > max(e.max() * 0.02, 0.0015))[0]
    if len(loud) == 0:
        return x
    a = max(0, loud[0] * hop - int(0.04 * RATE))
    b = min(len(x), (loud[-1] + 1) * hop + int(0.10 * RATE))
    return x[a:b]


def level(x):
    e = frames(x, RATE // 50)
    e = e[e > e.max() * 0.1]
    gain = 10 ** (TARGET_DB / 20) / np.sqrt(np.mean(e**2))
    gain = min(gain, 0.89 / np.abs(x).max())
    x = x * gain
    n = int(0.01 * RATE)
    x[:n] *= np.linspace(0, 1, n)
    x[-n:] *= np.linspace(1, 0, n)
    return x


def save(x, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    subprocess.run(
        ["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "1",
         "-i", "-", "-b:a", "64k", path],
        input=x.astype(np.float32).tobytes(), check=True,
    )


def key(text):
    """Letters only, to match a read line with its script despite respellings."""
    return re.sub(r"[\W\d_]|[\u064b-\u0652\u0670\u0640]", "", text.lower())


def main():
    batches = {
        lang: json.load(open(os.path.join(sys.argv[1], f"{lang}.json"), encoding="utf-8"))
        for lang in VOICES.values()
    }
    cache = "build/audio/takes"
    os.makedirs(cache, exist_ok=True)
    for status in sys.argv[2:]:
        for take in json.load(open(status, encoding="utf-8"))["media"]:
            lang = VOICES[take["voice"]["voice_id"]]
            lines = take["prompt"].split("\n")
            batch = next(
                b for b in batches[lang]
                if len(b) == len(lines)
                and sum(key(i["text"]) == key(l) for i, l in zip(b, lines)) >= len(b) * 0.6
            )
            mp3 = os.path.join(cache, take["generation_id"] + ".mp3")
            if not os.path.exists(mp3):
                urllib.request.urlretrieve(take["url"], mp3)
            x = decode(mp3)
            words = [w for w in take["words"] if w["type"] == "word"]
            if [w["text"] for w in words] != take["prompt"].split():
                print("word mismatch", take["generation_id"], lines[0])
                continue
            cuts, at = [0.0], 0
            pauses = silences(x, lines)
            if pauses:
                cuts += pauses
            for line in [] if pauses else lines[:-1]:
                at += len(line.split())
                last = next(w for w in reversed(words[:at]) if key(w["text"]) or w["text"][0].isalnum())
                cuts.append(split_point(x, last, words[at]))
            cuts.append(len(x) / RATE)
            for item, a, b in zip(batch, cuts, cuts[1:]):
                clip = level(trim(x[int(a * RATE) : int(b * RATE)]).copy())
                for path in item["files"]:
                    save(clip, path)
            print(lang, take["generation_id"], len(lines), "clips", "(by pauses)" if pauses else "")


if __name__ == "__main__":
    main()
