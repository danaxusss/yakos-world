#!/usr/bin/env python3
"""Compose the sticker of the sun and moon letters game from the sun and moon
pictures: day on one side, night on the other. Run from the repository root."""

from PIL import Image, ImageDraw, ImageFilter

S = 1020  # drawn four times larger, then scaled down
OUT = "assets/pictures/stickers/games/sun_moon.png"


def disc(radius, fill):
    im = Image.new("L", (S, S), 0)
    c = S // 2
    ImageDraw.Draw(im).ellipse((c - radius, c - radius - 8, c + radius, c + radius - 8), fill=fill)
    return im


scene = Image.new("RGBA", (S, S), "#8ED6F5")
draw = ImageDraw.Draw(scene)
draw.polygon([(S * 0.62, 0), (S, 0), (S, S), (S * 0.38, S)], fill="#39498F")
for x, y, r in [(600, 800, 12), (900, 480, 13), (700, 190, 12), (820, 260, 8), (720, 860, 8)]:
    draw.ellipse((x - r, y - r, x + r, y + r), fill="#FFE9A0")
for name, size, at in [("sun", 450, (95, 180)), ("moon", 420, (490, 400))]:
    picture = Image.open(f"assets/pictures/memory/{name}.png").convert("RGBA")
    scale = size / max(picture.size)
    picture = picture.resize([round(v * scale) for v in picture.size], Image.LANCZOS)
    scene.alpha_composite(picture, at)

sticker = Image.new("RGBA", (S, S), (0, 0, 0, 0))
shadow = disc(490, 70).filter(ImageFilter.GaussianBlur(10))
sticker.paste((60, 60, 60, 255), (0, 10), shadow)
sticker.paste((255, 255, 255, 255), (0, 0), disc(490, 255))
sticker.paste(scene, (0, 0), disc(450, 255))
sticker.resize((255, 255), Image.LANCZOS).save(OUT, optimize=True)
