#!/usr/bin/env python3
"""Draw the picture-card illustrations (zoo animals, memory cards, Noor Garden).

Run from the repository root:

    pip install cairosvg
    python3 tools/art/make_pictures.py            # write every picture
    python3 tools/art/make_pictures.py --sheet    # also write a contact sheet

Each picture is an SVG drawn in code (tools/art/pictures_*.py), so it can be
changed and redrawn. The script writes a 512 x 512 PNG with a transparent
background to assets/pictures/<group>/<name>.png. When an illustrator's
picture replaces one, save it under the same name and drop its function.
"""

import argparse
import io
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import cairosvg  # noqa: E402

import pictures_memory  # noqa: E402
import pictures_noor  # noqa: E402
import pictures_zoo  # noqa: E402

GROUPS = {
    "zoo": pictures_zoo.PICTURES,
}

GROUPS["memory"] = pictures_memory.PICTURES
GROUPS.update(pictures_noor.GROUPS)

SIZE = 512


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--sheet", action="store_true", help="write /tmp/pictures_<group>.png")
    parser.add_argument("--only", help="only this group")
    args = parser.parse_args()
    for group, pictures in GROUPS.items():
        if args.only and group != args.only:
            continue
        out_dir = os.path.join("assets", "pictures", group)
        os.makedirs(out_dir, exist_ok=True)
        pngs = []
        for name, draw in pictures.items():
            text = draw()
            png = cairosvg.svg2png(bytestring=text.encode(), output_width=SIZE, output_height=SIZE)
            path = os.path.join(out_dir, f"{name}.png")
            with open(path, "wb") as f:
                f.write(png)
            pngs.append((name, png))
        print(f"{group}: {len(pngs)} pictures")
        if args.sheet:
            from PIL import Image

            cols = 5
            rows = (len(pngs) + cols - 1) // cols
            sheet = Image.new("RGBA", (cols * 260, rows * 260), (236, 246, 244, 255))
            for i, (_, png) in enumerate(pngs):
                im = Image.open(io.BytesIO(png)).resize((256, 256), Image.LANCZOS)
                sheet.alpha_composite(im, ((i % cols) * 260 + 2, (i // cols) * 260 + 2))
            sheet.save(f"/tmp/pictures_{group.replace('/', '_')}.png")


if __name__ == "__main__":
    main()
