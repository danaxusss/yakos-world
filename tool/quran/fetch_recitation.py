"""Downloads a temporary Warsh recitation, ayah by ayah, onto THIS machine only.

Until a qualified qari records the Noor Garden surahs for the project (see
docs/PLAN.md), developers can hear the read-along with a public Warsh
recitation from EveryAyah (https://everyayah.com), by default Ibrahim
Al-Dosary, Warsh 'an Nafi'.

The recitations belong to their reciters and publishers, and no licence for
redistribution has been confirmed, so the files are NOT committed: they are
git-ignored and stay on the machine that runs this script. Do not ship a
release build made with them.

Usage (from the repository root):
    python3 -I tool/quran/fetch_recitation.py
"""

import json
import os
import urllib.request

RECITER = "warsh/warsh_ibrahim_aldosary_128kbps"
BASE = f"https://everyayah.com/data/{RECITER}/"
PACK = "assets/content/noor/surahs.json"
OUT = "assets/audio/quran/warsh/"


def main() -> None:
    with open(PACK, encoding="utf-8") as f:
        surahs = json.load(f)["surahs"]
    os.makedirs(OUT, exist_ok=True)
    for surah in surahs:
        for ayah in surah["ayat"]:
            name = f"{surah['number']:03d}{ayah['number']:03d}.mp3"
            target = os.path.join(OUT, name)
            if os.path.exists(target):
                continue
            print("Downloading", name)
            urllib.request.urlretrieve(BASE + name, target)
    print("Done. Listen to 001001.mp3: in Warsh it must start with")
    print("'al-hamdu lillah' (the basmala is not an ayah). If it is the")
    print("basmala, the numbering does not match the text; tell the team.")


if __name__ == "__main__":
    main()
