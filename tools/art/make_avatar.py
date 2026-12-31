#!/usr/bin/env python3
"""Make a character's round menu face from its happy expression.

Usage (from the repository root):
    python3 tools/art/make_avatar.py lyna "#FFD9E3"

Reads assets/characters/<name>/expression_happy.png and writes
app_avatar.png beside it. Needs Pillow.
"""

import os
import sys

from PIL import Image, ImageChops, ImageDraw

SIZE = 384


def main():
    name, color = sys.argv[1:3]
    folder = os.path.join("assets", "characters", name)
    face = Image.open(os.path.join(folder, "expression_happy.png")).convert("RGBA")
    # The whole head fits in the disc; the shoulders run off its lower edge.
    big = SIZE * 4
    width = round(big * 0.84)
    face = face.resize((width, round(face.height * width / face.width)), Image.LANCZOS)
    out = Image.new("RGBA", (big, big), color)
    out.alpha_composite(face, ((big - width) // 2, big - face.height))
    disc = Image.new("L", (big, big), 0)
    ImageDraw.Draw(disc).ellipse((0, 0, big - 1, big - 1), fill=255)
    out.putalpha(ImageChops.multiply(out.getchannel("A"), disc))
    out.resize((SIZE, SIZE), Image.LANCZOS).save(
        os.path.join(folder, "app_avatar.png"), optimize=True)


if __name__ == "__main__":
    main()
