#!/usr/bin/env python3
"""Cut the painted scenes of each main character into app pictures.

Usage (from the repository root):
    python3 tools/art/cut_heroes.py <folder with the sheets> [sheet ...]

Sheets are named <character>_<number>.jpeg, such as fati_03.jpeg; heroes.json
lists the scenes on each number. <character>_<number>_<scene>.jpeg redoes one
scene of a sheet: a single picture that wins over the sheet. The sheets are
too big for the repository and are kept in the project's files.
Pictures go to assets/pictures/heroes/<character>/<scene>.webp.
Needs Pillow, numpy and scipy.
"""

import glob
import json
import os
import sys
import tempfile

import numpy as np
from PIL import Image

import cut_sheet as cs

HERE = os.path.dirname(os.path.abspath(__file__))
SIZE = {"panels": 640, "figures": 512, "circle": 384}


def cut(path, rows, kind, out):
    im = np.array(Image.open(path).convert("RGB")).astype(int)
    big, lab, _ = cs.figures(im, 0.06, titles=False)
    os.makedirs(out, exist_ok=True)
    for items, names in zip(cs.rows_of(big, [len(r) for r in rows]), rows):
        for item, name in zip(items, names):
            if name.startswith("-"):
                continue
            with tempfile.TemporaryDirectory() as tmp:
                png = os.path.join(tmp, "p.png")
                if kind == "panels":
                    cs.save_panel(im, item, png)
                elif kind == "circle":
                    cs.save_circle(im, item, png, rim=0.0)
                else:
                    cs.save(im, lab, item, png, False)
                pic = Image.open(png).convert("RGBA")
            pic.thumbnail((SIZE[kind],) * 2, Image.LANCZOS)
            pic.save(os.path.join(out, name.replace("/", "_") + ".webp"),
                     quality=86, method=6)


def main():
    folder, only = sys.argv[1], sys.argv[2:]
    specs = json.load(open(os.path.join(HERE, "heroes.json")))
    # Whole sheets first, so that redone scenes win.
    paths = sorted(glob.glob(os.path.join(folder, "*_[0-9][0-9]*.jpeg")),
                   key=lambda p: (os.path.basename(p).count("_") > 1, p))
    for path in paths:
        stem = os.path.basename(path)[:-5]
        if only and stem not in only:
            continue
        who, number, *scene = stem.split("_", 2)
        spec = specs[number]
        rows = spec["rows"]
        if scene:
            rows = [[n for r in rows for n in r
                     if n.replace("/", "_") == scene[0]]]
        cut(path, rows, spec["kind"], f"assets/pictures/heroes/{who}")


if __name__ == "__main__":
    main()
