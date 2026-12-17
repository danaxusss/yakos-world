#!/usr/bin/env python3
"""Make the app icon and splash images from Yako's round app icon.

Run from the repository root: python3 tools/art/make_app_icon.py
Needs Pillow. Reads assets/characters/yako/app_icon.png and writes
branding/. Then run:

    dart run flutter_launcher_icons
    dart run flutter_native_splash:create
"""

from PIL import Image, ImageDraw, ImageFilter

SRC = "assets/characters/yako/app_icon.png"
OUT = "branding"
SIZE = 1024
TEAL = (14, 178, 156, 255)


def round_face(diameter):
    """The face circle, trimmed inside its light rim, at [diameter]."""
    src = Image.open(SRC).convert("RGBA")
    w, h = src.size
    inset = int(min(w, h) * 0.035)
    face = src.crop((inset, inset, w - inset, h - inset))
    face = face.resize((diameter, diameter), Image.LANCZOS)
    mask = Image.new("L", (diameter * 4, diameter * 4), 0)
    ImageDraw.Draw(mask).ellipse((0, 0, diameter * 4 - 1, diameter * 4 - 1), 255)
    mask = mask.resize((diameter, diameter), Image.LANCZOS)
    face.putalpha(mask)
    return face


def centred(canvas, img):
    x = (canvas.width - img.width) // 2
    y = (canvas.height - img.height) // 2
    canvas.alpha_composite(img, (x, y))
    return canvas


def main():
    # Full-bleed square (iOS, macOS, Windows, web, legacy Android): the face
    # on the same teal, so the platform's own mask can cut any shape.
    icon = Image.new("RGBA", (SIZE, SIZE), TEAL)
    glow = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse((-200, -260, SIZE + 200, SIZE - 120), (255, 255, 255, 40))
    icon.alpha_composite(glow.filter(ImageFilter.GaussianBlur(80)))
    centred(icon, round_face(int(SIZE * 0.96)))
    icon.convert("RGB").save(f"{OUT}/app_icon.png")

    # Android adaptive foreground: keep the face inside the 66% safe zone.
    fg = centred(Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0)), round_face(int(SIZE * 0.64)))
    fg.save(f"{OUT}/app_icon_foreground.png")

    # Splash: the round face on a transparent background.
    centred(Image.new("RGBA", (768, 768), (0, 0, 0, 0)), round_face(640)).save(
        f"{OUT}/splash.png"
    )


if __name__ == "__main__":
    main()
