"""Make the Google Play feature graphic (1024x500) in each app language.

Usage: python3 tools/store/make_feature_graphic.py
Writes branding/store/feature_graphic_{en,ar,fr}.png. Needs Pillow with raqm
(for Arabic shaping). Uses only the app's own art and fonts.
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'branding' / 'store'
W, H = 1024, 500

TEXT = {
    'en': ('Learn and play, ages 2 to 8', 'No ads · Works offline · Free'),
    'fr': ('Apprendre en jouant, de 2 à 8 ans', 'Sans pub · Hors ligne · Gratuit'),
    'ar': ('نتعلّم ونلعب، من سنتين إلى 8 سنوات', 'بلا إعلانات · بلا إنترنت · مجاني'),
}


def font(lang, size, bold=True):
    if lang == 'ar':
        return ImageFont.truetype(str(ROOT / 'assets/fonts/NotoNaskhArabic.ttf'), size,
                                  layout_engine=ImageFont.Layout.RAQM)
    name = 'Andika-Bold.ttf' if bold else 'Andika-Regular.ttf'
    return ImageFont.truetype(str(ROOT / 'assets/fonts' / name), size)


def sprite(rel, height):
    im = Image.open(ROOT / rel).convert('RGBA')
    im = im.crop(im.getbbox())
    return im.resize((round(im.width * height / im.height), height), Image.LANCZOS)


def background():
    bg = Image.new('RGB', (W, H))
    top, bottom = (138, 206, 232), (246, 231, 200)
    d = ImageDraw.Draw(bg)
    for y in range(H):
        t = y / (H - 1)
        d.line([(0, y), (W, y)], fill=tuple(round(a + (b - a) * t) for a, b in zip(top, bottom)))
    # sand island under the characters
    d.ellipse([-120, 380, 620, 620], fill=(240, 214, 160))
    return bg.convert('RGBA')


def make(lang):
    rtl = lang == 'ar'
    im = background()
    chars = [
        ('assets/characters/fati/pose_clapping.png', 235),
        ('assets/characters/jasmine/pose_high_five.png', 270),
        ('assets/characters/yako/pose_jumping.png', 300),
        ('assets/characters/jawhar/pose_clapping.png', 275),
    ]
    # Yako jumps between his cousins.
    xs = [8, 390, 112, 318]
    order = [0, 1, 3, 2]
    chars = [chars[i] for i in order]
    xs = [xs[i] for i in order]
    if rtl:
        xs = [W - x for x in xs]
    for (rel, h), x in zip(chars, xs):
        s = sprite(rel, h)
        px = x - s.width if rtl else x
        im.alpha_composite(s, (px, H - 40 - h + (10 if h < 300 else 0)))
    for rel, (x, y) in [('assets/pictures/art_stamps/sun.png', (925, 20)),
                        ('assets/pictures/art_stamps/star.png', (545, 30))]:
        s = sprite(rel, 80)
        im.alpha_composite(s, (W - x - s.width if rtl else x, y))
    d = ImageDraw.Draw(im)
    sub, tag = TEXT[lang]
    cx = 270 if rtl else W - 270
    # The logo carries the name in both scripts.
    logo = sprite('branding/logo.png', 355)
    im.alpha_composite(logo, (cx - logo.width // 2, 12))
    kw = {'direction': 'rtl', 'language': 'ar'} if rtl else {}
    for text, size, y, colour, bold in [(sub, 34, 402, (60, 60, 60), True),
                                         (tag, 26, 452, (170, 80, 45), False)]:
        f = font(lang, size, bold)
        while d.textlength(text, font=f, **kw) > 400:
            size -= 2
            f = font(lang, size, bold)
        d.text((cx, y), text, font=f, fill=colour, anchor='mm', **kw)
    OUT.mkdir(parents=True, exist_ok=True)
    im.convert('RGB').save(OUT / f'feature_graphic_{lang}.png', optimize=True)


if __name__ == '__main__':
    for lang in TEXT:
        make(lang)
    # Play also needs a 512x512 icon.
    Image.open(ROOT / 'branding/app_icon.png').convert('RGB').resize((512, 512), Image.LANCZOS) \
        .save(OUT / 'play_icon_512.png', optimize=True)
    print('Wrote', OUT)
