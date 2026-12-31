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
    """Every ARB message without placeholders: ui/<key>.mp3.

    Includes the picture stories (lib/activities/story/): each page's
    narrated line, the titles and the story feedback are ARB messages
    (story* keys), played as ui/<key>.mp3. Counting in stories plays
    numbers/<n>.mp3.
    """
    arb = load(f"lib/l10n/app_{lang}.arb")
    for key, text in arb.items():
        if key.startswith("@") or "{" in text:
            continue
        # The sun and moon letters game is only shown in Arabic.
        if key.startswith("sunMoon") and lang != "ar":
            continue
        # Rhyme pairs is only shown in English.
        if key.startswith("rhymePairs") and lang != "en":
            continue
        yield audio(lang, "ui", key), text


def ui_prompt_clips(lang):
    """ARB messages whose placeholder is said by another clip: ui/<key>.mp3.

    The app plays this clip, then the clip for the placeholder (a letter
    sound, an animal sound, a colour...), so it is recorded without it.
    """
    arb = load(f"lib/l10n/app_{lang}.arb")
    for key in PROMPT_KEYS:
        message = arb[key]
        # "Where is {thing}?" -> "Where is…"; "Listen: {sound}. Which…" ->
        # "Listen. Which…".
        if re.search(r"\{\w+\}\W*$", message):
            text = re.sub(r"[\s:]*\{\w+\}\W*$", "", message) + "…"
        else:
            text = re.sub(r"[:\s]*\{\w+\}", "", message)
        yield audio(lang, "ui", key), re.sub(r"\s+", " ", text).strip()


# Messages with a placeholder that are played as "this clip + another clip".
PROMPT_KEYS = [
    "letterSoundsInstruction",
    "tryAgainHint",
    "harakatInstruction",
    "dotsGameInstruction",
    "dotsGameMadeOther",
    "zooInstruction",
    "whereIs",
    "findNumberInstruction",
    "blendingInstruction",
    "sightWordsInstruction",
    "syllablesInstruction",
    "gamesABalloonsInstruction",
    "gamesAFirstSoundInstruction",
    "gamesAFeedCamelInstruction",
    "fairShareEveryoneHas",
    "balanceInstruction",
    "balanceThatMakes",
]


# Everyone a child can play as: (name, girl, an animal or robot friend), the
# places in the stories, and the messages that name someone. Read from
# lib/characters/cast.dart, so a new character or line is listed by itself.
def cast_clips(lang):
    """Lines about another character: ui/<template>_<who>[_<who>].mp3."""
    with open("lib/characters/cast.dart", encoding="utf-8") as f:
        code = f.read()
    everyone = {
        m[1]: (m[2] == "true", "Friend." in m[3])
        for m in re.finditer(r"^  (\w+)\(girl: (true|false)(.*?)\)[,;]", code, re.M)
    }
    arb = load(f"lib/l10n/app_{lang}.arb")

    def name(who):
        kind = "friend" if everyone[who][1] else "storyName"
        return arb[kind + who.capitalize()]

    lines = [("castHello", ["yako"], True)]
    for m in re.finditer(r"^    '\w+': \((.*?)\),$", code, re.M | re.S):
        template = re.search(r"'(cast\w+)'", m[1])
        if template:
            roles = re.findall(r"GameCharacter\.(\w+)", m[1])
            lines.append((template[1], roles, m[1].rstrip(", \n").endswith("true")))
    seen = set()
    for hero in everyone:
        for template, roles, kids_only in lines:
            if hero == "yako" or kids_only and everyone[hero][1]:
                continue
            who = [{"yako": hero, hero: "yako"}.get(r, r) for r in roles]
            clip = "_".join([template, *who])
            if who == roles or clip in seen:
                continue
            seen.add(clip)
            girls = [everyone[w][0] for w in who]
            girl = all(girls) if template == "castEatTogether" else girls[0]
            args = {"name": name(who[0]), "other": name(who[-1]), "gender": "girl" if girl else "boy"}
            yield audio(lang, "ui", clip), icu(arb[template], args)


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
        seen = set()
        for pair in load(path)["pairs"]:
            # The forms of one Arabic letter share its name's recording.
            clip = pair.get("clip", pair["id"])
            if clip not in seen:
                seen.add(clip)
                yield audio(lang, "letter_match", clip), pair["say"]


def spell_it_clips(lang):
    """Spell it: the words; most clips are shared with other packs."""
    path = f"assets/content/spell_it/{lang}.json"
    if os.path.exists(path):
        for item in load(path)["words"]:
            folder, name = item["clip"].split("/")
            yield audio(lang, folder, name), item["word"]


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


def word_pack_clips(lang):
    """Colours and shapes: <pack>/<id>.mp3 and <pack>/<id>_the.mp3."""
    for name in ["colors", "shapes"]:
        for item in load(f"assets/content/{name}/{name}.json")["items"]:
            yield audio(lang, name, item["id"]), item["words"][lang]
            yield audio(lang, name, f"{item['id']}_the"), item["the"][lang]


def animal_clips(lang):
    for item in load("assets/content/zoo/animal_sounds.json")["items"]:
        yield audio(lang, "animals", item["id"]), item["words"][lang]


def sequence_clips(lang):
    """Wudu, salah and helping steps: sequence/<pack id>_<step id>.mp3."""
    for name in [
        "noor/wudu", "noor/salah",
        "values/tidy_toys", "values/set_table", "values/water_plant", "values/share_snack",
    ]:
        pack = load(f"assets/content/{name}.json")
        for step in pack["steps"]:
            yield audio(lang, "sequence", f"{pack['id']}_{step['id']}"), step["words"][lang]


def kind_clips(lang):
    for s in load("assets/content/noor/kind_choices.json")["scenarios"]:
        yield audio(lang, "kind", s["id"]), s["prompt"][lang]
        for side in ["kind", "other"]:
            option = s[side]
            yield audio(lang, "kind", f"{s['id']}_{option['picture']}"), option["words"][lang]


def dua_clips(lang):
    """Du'a scenes in each language, and the du'a itself (Arabic only)."""
    for item in load("assets/content/noor/duas.json")["items"]:
        if lang == "ar":
            yield audio("ar", "dua", item["id"]), item["arabic"]
        yield audio(lang, "dua", f"{item['id']}_scene"), item["scene"][lang]


def homes_clips(lang):
    """Where do I live?: animal names (shared animals/ folder) and homes."""
    pack = load("assets/content/zoo/homes.json")
    for item in pack["items"]:
        yield audio(lang, pack["item_audio"], item["id"]), item["words"][lang]
    for basket in pack["baskets"]:
        yield audio(lang, pack["basket_audio"], basket["id"]), basket["words"][lang]


def sun_moon_clips(lang):
    """Sun and moon letters (Arabic only): the words and the two baskets."""
    if lang != "ar":
        return
    pack = load("assets/content/sun_moon/ar.json")
    for thing in [*pack["baskets"], *pack["items"]]:
        yield audio(lang, "sun_moon", thing["id"]), thing["words"][lang]


def scene_choice_clips(lang):
    """Scene-choice packs: <pack id>/choice_<id>.mp3 and story scenes."""
    for name in ["good_deeds", "feelings", "manners"]:
        pack = load(f"assets/content/values/{name}.json")
        for choice in pack["choices"]:
            yield audio(lang, pack["id"], f"choice_{choice['id']}"), choice["words"][lang]
        for scene in pack["scenes"]:
            if scene.get("prompt"):
                yield audio(lang, pack["id"], scene["id"]), scene["prompt"][lang]


def noor_quiz_clips(lang):
    """Noor Garden quizzes: <pack id>/<id>_question.mp3 and <id>.mp3 (the fact)."""
    for name in ["pillars", "ramadan_eid", "creation", "names_of_allah"]:
        pack = load(f"assets/content/noor/{name}.json")
        for item in pack["items"]:
            if item.get("question"):
                yield audio(lang, pack["id"], f"{item['id']}_question"), item["question"][lang]
            yield audio(lang, pack["id"], item["id"]), item["fact"][lang]


def subtracting_clips(lang):
    arb = load(f"lib/l10n/app_{lang}.arb")
    # Matches takeAway in lib/activities/number_choice/number_game.dart.
    for left in range(1, 10):
        for taken in range(1, max(1, min(left, 10 - left)) + 1):
            total = left + taken
            yield audio(lang, "subtracting", f"{total}_minus_{taken}"), icu(
                arb["differenceAnswer"], {"total": total, "taken": taken, "left": left}
            )


def clock_clips(lang):
    arb = load(f"lib/l10n/app_{lang}.arb")
    for hour in range(1, 13):
        yield audio(lang, "clock", f"{hour}_00"), icu(arb["clockOClock"], {"hour": hour})
        yield audio(lang, "clock", f"{hour}_30"), icu(arb["clockHalfPast"], {"hour": hour})


def dirham_clips(lang):
    arb = load(f"lib/l10n/app_{lang}.arb")
    # Matches dirhamRange in lib/activities/number_choice/number_game.dart.
    for n in range(1, 21):
        yield audio(lang, "dirhams", n), icu(arb["dirhamCount"], {"count": n, "_lang": lang})


def baby_animal_clips(lang):
    """The whole question (animals/<id>_ask.mp3) and the mother or home."""
    arb = load(f"lib/l10n/app_{lang}.arb")
    for pair in load("assets/content/zoo/baby_animals.json")["pairs"]:
        mother = pair["kind"] == "mother"
        ask = icu(
            arb["babyAnimalsMother" if mother else "babyAnimalsHome"],
            {"baby": pair["the"][lang], "animal": pair["the"][lang]},
        )
        yield audio(lang, "animals", f"{pair['id']}_ask"), ask[0].upper() + ask[1:]
        yield audio(lang, "animals", f"{pair['id']}_{pair['kind']}"), pair["answer"][lang]


def connect_dots_clips(lang):
    for picture in load("assets/content/connect_dots/pictures.json")["pictures"]:
        yield audio(lang, "connect_dots", picture["id"]), picture["said"][lang]


def tifinagh_clips(lang):
    for pair in load(f"assets/content/tifinagh/{lang}.json")["pairs"]:
        yield audio(lang, "tifinagh", pair.get("clip", pair["id"])), pair["say"]


def build_word_clips(lang):
    """Build the word (Arabic): letter names and words, mostly shared clips."""
    if lang == "ar":
        pack = load("assets/content/build_word/ar.json")
        for letter in pack["letters"].values():
            yield f"assets/audio/ar/{letter['clip']}.mp3", letter["say"]
        for word in pack["words"]:
            yield f"assets/audio/ar/{word['clip']}.mp3", word["word"]


def rhyme_clips(lang):
    """rhymes/<id>_0.mp3 is the title, then one clip per line."""
    for rhyme in load(f"assets/content/rhymes/{lang}.json")["rhymes"]:
        for i, line in enumerate([rhyme["title"], *rhyme["lines"]]):
            yield audio(lang, "rhymes", f"{rhyme['id']}_{i}"), line.strip()


def rhyme_pair_clips(lang):
    """Rhyme pairs (English only): one clip per word, some shared with other games."""
    path = f"assets/content/rhyme_pairs/{lang}.json"
    if os.path.exists(path):
        for pair in load(path)["pairs"]:
            for word in pair["words"]:
                yield f"assets/audio/{lang}/{word['clip']}.mp3", word["word"]


def book_clips(lang):
    """books/<id>_0.mp3 is the title on the cover, then one clip per page."""
    for name in load("assets/content/books/shelf.json")["books"]:
        text = load(f"assets/content/books/{name}.json")["languages"].get(lang)
        if text:
            for i, page in enumerate([text["title"], *text["pages"]]):
                yield audio(lang, "books", f"{name}_{i}"), page


SOURCES = [
    ui_clips,
    ui_prompt_clips,
    cast_clips,
    word_pack_clips,
    animal_clips,
    homes_clips,
    sun_moon_clips,
    scene_choice_clips,
    sequence_clips,
    kind_clips,
    dua_clips,
    number_clips,
    counting_clips,
    adding_clips,
    tap_choice_clips,
    letter_match_clips,
    spell_it_clips,
    tracing_clips,
    memory_clips,
    noor_quiz_clips,
    subtracting_clips,
    clock_clips,
    dirham_clips,
    baby_animal_clips,
    connect_dots_clips,
    tifinagh_clips,
    build_word_clips,
    rhyme_clips,
    rhyme_pair_clips,
    book_clips,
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
