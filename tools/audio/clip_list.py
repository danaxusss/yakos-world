#!/usr/bin/env python3
"""List every voice clip the app asks for, as a recording script.

Run from the repository root:

    python3 tools/audio/clip_list.py            # all languages
    python3 tools/audio/clip_list.py ar --missing

Writes build/audio/<lang>_clips.csv with one row per clip: the asset path to
save the recording as, the text to read, and whether the file exists yet.
Prints a short summary, and warns when a clip folder is not listed in
pubspec.yaml (the app could not load it).

The app falls back to the device voice for any missing clip, so a partial
recording is fine. When an activity adds a new kind of clip, add a source to
SOURCES below.
"""

import argparse
import csv
import glob
import json
import os
import re

LANGS = ["en", "ar", "fr"]
OUT_DIR = "build/audio"


def audio(lang, folder, name):
    return f"assets/audio/{lang}/{folder}/{name}.mp3"


def load(path):
    with open(path, encoding="utf-8") as f:
        return json.load(f)


# --- ICU messages ----------------------------------------------------------


def _split_cases(body):
    """Parse 'one{..} other{..}' into a dict, respecting nested braces."""
    cases, i = {}, 0
    while i < len(body):
        m = re.compile(r"\s*(=?\w+)\s*\{").match(body, i)
        if not m:
            break
        depth, j = 1, m.end()
        while depth:
            depth += {"{": 1, "}": -1}.get(body[j], 0)
            j += 1
        cases[m.group(1)] = body[m.end() : j - 1]
        i = j
    return cases


def plural_category(lang, n):
    """CLDR plural category for a whole number, as Flutter's intl uses it.

    Arabic needs this: 3 to 10 take "few" (3 سمكات), 11 to 99 take "many".
    """
    if lang == "ar":
        if n == 0:
            return "zero"
        if n == 1:
            return "one"
        if n == 2:
            return "two"
        if 3 <= n % 100 <= 10:
            return "few"
        if 11 <= n % 100 <= 99:
            return "many"
        return "other"
    if lang == "fr":
        return "one" if n in (0, 1) else "other"
    return "one" if n == 1 else "other"


def icu(message, args):
    """Fill a simple ICU message (placeholders, plural and select)."""
    out, i = "", 0
    while i < len(message):
        if message[i] != "{":
            out += message[i]
            i += 1
            continue
        depth, j = 1, i + 1
        while depth:
            depth += {"{": 1, "}": -1}.get(message[j], 0)
            j += 1
        inner = message[i + 1 : j - 1]
        parts = [p.strip() for p in inner.split(",", 2)]
        name = parts[0]
        value = args[name]
        if len(parts) == 1:
            out += str(value)
        else:
            cases = _split_cases(parts[2])
            if parts[1] == "plural":
                case = cases.get(f"={value}") or cases.get(
                    plural_category(args.get("_lang", "en"), value)
                ) or cases["other"]
            else:
                case = cases.get(str(value), cases["other"])
            out += icu(case, args)
        i = j
    return out


# --- Sources -----------------------------------------------------------------


def ui_clips(lang):
    """Every ARB message without placeholders: ui/<key>.mp3."""
    arb = load(f"lib/l10n/app_{lang}.arb")
    for key, text in arb.items():
        if key.startswith("@") or "{" in text:
            continue
        yield audio(lang, "ui", key), text


def number_clips(lang):
    """Numbers 0 to 20, said on their own: numbers/<n>.mp3."""
    for n in range(0, 21):
        yield audio(lang, "numbers", n), str(n)


def counting_clips(lang):
    arb = load(f"lib/l10n/app_{lang}.arb")
    # Matches countingRange in lib/activities/counting/counting.dart.
    for n in range(1, 11):
        yield audio(lang, "counting", f"fish_{n}"), icu(arb["fishCount"], {"count": n, "_lang": lang})


def adding_clips(lang):
    arb = load(f"lib/l10n/app_{lang}.arb")
    # Matches addingRange in lib/activities/number_choice/number_game.dart.
    for total in range(2, 11):
        for a in range(1, total):
            b = total - a
            yield audio(lang, "adding", f"{a}_plus_{b}"), icu(
                arb["sumAnswer"], {"a": a, "b": b, "total": total, "_lang": lang}
            )


def tap_choice_clips(lang):
    """Packs with items {id, sound, word}: <pack id>/<id>_sound and _word."""
    for path in sorted(glob.glob(f"assets/content/*/{lang}.json")):
        pack = load(path)
        items = pack.get("items")
        if not items or not isinstance(items[0], dict) or "sound" not in items[0]:
            continue
        for item in items:
            yield audio(lang, pack["id"], f"{item['id']}_sound"), item["sound"]
            yield audio(lang, pack["id"], f"{item['id']}_word"), item["word"]


def letter_match_clips(lang):
    path = f"assets/content/letter_match/{lang}.json"
    if os.path.exists(path):
        for pair in load(path)["pairs"]:
            yield audio(lang, "letter_match", pair["id"]), pair["say"]


def tracing_clips(lang):
    paths = [f"assets/content/tracing/{lang}.json", "assets/content/tracing/numbers.json"]
    for path in paths:
        if os.path.exists(path):
            for item in load(path)["items"]:
                yield audio(lang, "tracing", item["id"]), item["say"]


def memory_clips(lang):
    for item in load("assets/content/memory/pictures.json")["items"]:
        word = item["words"].get(lang)
        if word:
            yield audio(lang, "memory", item["id"]), word


SOURCES = [
    ui_clips,
    number_clips,
    counting_clips,
    adding_clips,
    tap_choice_clips,
    letter_match_clips,
    tracing_clips,
    memory_clips,
]


# --- Main --------------------------------------------------------------------


def clips(lang):
    seen = {}
    for source in SOURCES:
        for path, text in source(lang):
            seen.setdefault(path, text)
    return seen


def listed_folders():
    with open("pubspec.yaml", encoding="utf-8") as f:
        return set(re.findall(r"^\s*-\s*(assets/\S+/)\s*$", f.read(), re.M))


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("langs", nargs="*", default=LANGS)
    parser.add_argument("--missing", action="store_true", help="only list clips not recorded yet")
    args = parser.parse_args()

    os.makedirs(OUT_DIR, exist_ok=True)
    folders = listed_folders()
    unlisted = set()
    for lang in args.langs:
        rows = []
        for path, text in clips(lang).items():
            exists = os.path.exists(path)
            if os.path.dirname(path) + "/" not in folders:
                unlisted.add(os.path.dirname(path) + "/")
            if args.missing and exists:
                continue
            rows.append((path, text, "yes" if exists else "no"))
        out = os.path.join(OUT_DIR, f"{lang}_clips.csv")
        with open(out, "w", newline="", encoding="utf-8") as f:
            writer = csv.writer(f)
            writer.writerow(["file", "text", "recorded"])
            writer.writerows(rows)
        done = sum(1 for r in rows if r[2] == "yes")
        print(f"{lang}: {len(rows)} clips listed, {done} recorded -> {out}")
    for folder in sorted(unlisted):
        print(f"warning: {folder} is not listed in pubspec.yaml")
    return 1 if unlisted else 0


if __name__ == "__main__":
    raise SystemExit(main())
