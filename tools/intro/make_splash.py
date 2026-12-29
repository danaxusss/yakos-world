#!/usr/bin/env python3
"""Make the splash pictures: the logo's little Earth, where the intro starts.

Run from the repository root: python3 tools/intro/make_splash.py <globe.png>
(the full-size globe cut by cut_logo.py). Then run:

    dart run flutter_native_splash:create
"""

import sys

from PIL import Image

globe = Image.open(sys.argv[1]).convert("RGBA")
# Android 12 shows only a circle two thirds as wide as its picture.
for name, size, width in [("splash", 768, 600), ("splash_android12", 1152, 620)]:
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    height = round(globe.height * width / globe.width)
    art = globe.resize((width, height), Image.LANCZOS)
    canvas.alpha_composite(art, ((size - width) // 2, (size - height) // 2))
    canvas.save(f"branding/{name}.png")
