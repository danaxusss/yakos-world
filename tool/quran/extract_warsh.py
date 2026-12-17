"""Copies short surahs verbatim from the KFGQPC Warsh data into a content pack.

Quran text is never typed by hand in this project (see CLAUDE.md). This tool
reads `warshData_v10.json` from the King Fahd Glorious Quran Printing Complex
(https://qurancomplex.gov.sa/en/techquran/dev/, mirrored at
https://github.com/thetruetruth/quran-data-kfgqpc, folder `warsh/data/`) and
writes the chosen surahs unchanged to `assets/content/noor/surahs.json`.

Usage (run from the repository root):
    python3 -I tool/quran/extract_warsh.py path/to/warshData_v10.json
"""

import json
import sys

# Al-Fatiha first, then the last surahs of juz' 'Amma, shortest first.
SURAHS = [1, 112, 113, 114]
OUT = "assets/content/noor/surahs.json"


def main(source_path: str) -> None:
    with open(source_path, encoding="utf-8-sig") as f:
        rows = json.load(f)
    surahs = []
    for number in SURAHS:
        ayat = sorted(
            (r for r in rows if r["sura_no"] == number), key=lambda r: r["aya_no"]
        )
        if not ayat:
            raise SystemExit(f"Surah {number} not found in {source_path}")
        surahs.append(
            {
                "number": number,
                "name_ar": ayat[0]["sura_name_ar"],
                "name_en": ayat[0]["sura_name_en"],
                "ayat": [{"number": r["aya_no"], "text": r["aya_text"]} for r in ayat],
            }
        )
    pack = {
        "id": "short_surahs",
        "riwaya": "warsh",
        "source": {
            "name": "King Fahd Glorious Quran Printing Complex (KFGQPC), "
            "Uthmanic Warsh data v10",
            "url": "https://qurancomplex.gov.sa/en/techquran/dev/",
            "note": "Copied verbatim by tool/quran/extract_warsh.py. Do not edit.",
        },
        "review": "pending",
        "surahs": surahs,
    }
    with open(OUT, "w", encoding="utf-8") as f:
        json.dump(pack, f, ensure_ascii=False, indent=2)
        f.write("\n")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    main(sys.argv[1])
