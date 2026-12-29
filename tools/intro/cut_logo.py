#!/usr/bin/env python3
"""Cut the logo sheet into see-through parts for the intro animation.

Run from the repository root (needs Pillow, numpy, scipy):

    python3 tools/intro/cut_logo.py [out folder, default build/logo]

Reads art/sheets/logo.jpg. Writes full-size parts, their places
(layers.json) and the joined logo (full.png) to the out folder, and the parts
the app uses, at 80%, to assets/intro/. The places are copied by hand into
lib/intro/logo_stage.dart. The numbers below fit this one drawing.
"""

import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

OUT = sys.argv[1] if len(sys.argv) > 1 else "build/logo"
os.makedirs(OUT, exist_ok=True)

im = Image.open("art/sheets/logo.jpg").convert("RGB")
X0, Y0, X1, Y1 = 700, 60, 2000, 1470
im = im.crop((X0, Y0, X1, Y1))
a = np.asarray(im).astype(float)
H, W = a.shape[:2]
mn = a.min(2)
nw = mn < 215
E8 = np.ones((3, 3))
BR = np.array([74, 33, 26.0])
# background: white connected to the border
wl, _ = nd.label(~nw)
bg = np.isin(wl, np.unique(np.r_[wl[0], wl[-1], wl[:, 0], wl[:, -1]]))
white = wl == wl[440, 575]  # white inside the sticker (left of the Y)... checked below
plate_core = nd.binary_fill_holes(white)
lab, n = nd.label(nw & plate_core, E8)


def crop(name, mask, rgb, alpha=None, lift=True):
    """soft edges: alpha from how far an edge pixel is from white"""
    inner = nd.binary_erosion(mask, iterations=3)
    grown = nd.binary_dilation(mask, iterations=2) & (mask | ~nw)
    dark = np.clip((252 - mn) / (252 - 60), 0, 1)
    al = np.where(inner, 1, np.where(grown, dark, 0)) if alpha is None else alpha
    out = rgb.copy()
    if lift:
        edge = grown & ~inner
        out[edge & (dark < 0.95)] = BR
        out[~grown] = BR
    o = np.dstack([out, al * 255]).round().clip(0, 255).astype("uint8")
    ys, xs = np.where(o[..., 3] > 4)
    b = (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)
    Image.fromarray(o).crop(b).save(f"{OUT}/{name}.png")
    L[name] = [int(v) for v in b]


L = {}
# plate with its own full outline
OW = 11
dist = nd.distance_transform_edt(~plate_core)
Z = 3
big = np.asarray(
    Image.fromarray((plate_core * 255).astype("uint8")).resize(
        (W * Z, H * Z), Image.BICUBIC
    )
).astype(float)
core = nd.gaussian_filter(big, 5) > 127
db = nd.distance_transform_edt(~core) / Z


def down(v):
    return v.reshape(H, Z, W, Z).mean((1, 3))


al = down((db <= OW).astype(float))
wmix = down((db <= 1).astype(float))[..., None]
plate = BR * (1 - wmix) + 255 * wmix
crop("plate", plate_core, plate, al, False)
plate_zone = dist <= OW + 1
# letters: colour fills are seeds, brown goes to the nearest one
sat = a.max(2) - mn
fill = (a.max(2) > 135) & (sat > 60)


def split(comp, seeds):
    d = np.stack([nd.distance_transform_edt(~s) for s in seeds])
    k = d.argmin(0)
    out = []
    for i in range(len(seeds)):
        m = nd.binary_erosion(comp & (k == i), iterations=6)
        q, _ = nd.label(m)
        c = np.bincount(q.ravel())
        c[0] = 0
        out.append(
            nd.binary_dilation(q == c.argmax(), E8, iterations=7) & comp & (k == i)
        )
    return out


def comp(x, y):
    return nd.binary_fill_holes(nd.label(nw & plate_core, E8)[0] == lab[y, x])


def seed(x, y):
    v = fl[y, x]
    assert v, (x, y)
    return fl == v


fl, _ = nd.label(fill)


def big(b):  # largest fill in a box
    x0, y0, x1, y1 = b
    ids, c = np.unique(fl[y0:y1, x0:x1], return_counts=True)
    c[ids == 0] = 0
    return fl == ids[c.argmax()]


def solid(m):  # letter without filling counters
    return m


def whole(x0, y0, x1, y1):
    ids, c = np.unique(lab[y0:y1, x0:x1], return_counts=True)
    c[ids == 0] = 0
    return lab == ids[c.argmax()]


crop("en1_Y", whole(150, 500, 300, 700), a)
crop("en2_a", whole(330, 560, 500, 760), a)
k, o = split(
    whole(560, 500, 900, 760), [big((540, 462, 700, 759)), big((760, 560, 940, 740))]
)
crop("en3_k", k, a)
crop("en4_o", o, a)
crop("en5_apostrophe", whole(970, 480, 1030, 580), a)
crop("en6_s", whole(1050, 580, 1190, 760), a)
crop("en7_W", whole(100, 850, 400, 1080), a)
g = whole(430, 850, 960, 1060)
ring = np.zeros_like(g)
r, l = big((720, 870, 860, 1050)), big((885, 800, 955, 1060))
gl = fl.copy() * 0
glb = np.zeros_like(g)
glb[:, :702] = (fill & g)[:, :702]
G, R, Lm = split(g, [glb, r, l])
G[:, 701:] = False
G = nd.binary_fill_holes(G)
# close hairline cracks in the outline
closed = nd.binary_fill_holes(nd.binary_closing(G, iterations=4))
cracks = nd.binary_dilation(closed & ~G, iterations=2) & (mn > 120)
cracks &= nd.distance_transform_edt(closed) < 12
whole_globe, mn_before = a.copy(), mn
whole_globe[cracks] = BR
mn = np.where(cracks, 0, mn)
nw_before, nw = nw, nw & ~(closed & ~G)
crop("en8_globe", closed, whole_globe)
mn, nw = mn_before, nw_before
crop("en9_r", R, a)
crop("en10_l", Lm, a)
crop("en11_d", whole(990, 820, 1200, 1090), a)
crop("en12_sparkle", whole(625, 805, 670, 850), a)
# boy
rest = nw & ~(dist <= OW + 1.5)
rl, _ = nd.label(rest, E8)
boy = np.zeros_like(rest)
for i, s in enumerate(nd.find_objects(rl), 1):
    if s[0].start < 520 and (rl[s] == i).sum() > 400:
        boy |= rl == i
boy = nd.binary_fill_holes(boy)
rgb = a.copy()
near = dist <= OW + 1.5
EXT = 90
ext = boy.copy()
near2 = nd.binary_dilation(near, iterations=3)
for x in range(W):
    ys = np.where(boy[:, x])[0]
    if len(ys) < 8:
        continue
    y = ys[-1]
    if near2[y, x]:
        c = rgb[y - 5, x]
        if 800 < x < 850:
            c = rgb[y - 5, 870]
        if c.min() > 200:
            continue
        rgb[y - 4 : y + EXT, x] = c
        ext[y : y + EXT, x] = True
mn_save = mn.copy()
mn2 = mn.copy()
e = ext & ~boy
mn2[nd.binary_dilation(e, iterations=5) & ext] = 0
mn = mn2
crop("yako", ext, rgb)
mn = mn_save
# ribbon
rib = np.zeros_like(nw)
teal = fill & ~plate_core
tl, _ = nd.label(teal)
for i, s in enumerate(nd.find_objects(tl), 1):
    if s[0].start > 1090 and (tl[s] == i).sum() > 200:
        rib |= tl == i
rib = nd.binary_closing(np.pad(rib, 40), iterations=9)[40:-40, 40:-40]
rib = nd.binary_fill_holes(rib)
z = nd.distance_transform_edt(~rib) <= 13
low = nw & ~(dist <= OW + 1.5)
q, _ = nd.label(low, E8)
for i, s in enumerate(nd.find_objects(q), 1):
    if s[0].start > 1095 and (q[s] == i).sum() > 300:
        rib |= q == i
ribm = nd.binary_fill_holes((nw & z) | rib)
crop("ribbon_ar", ribm, a)
json.dump(dict(size=[W, H], layers=L), open(f"{OUT}/layers.json", "w"), indent=1)
# recompose
order = ["yako", "plate"] + [k for k in L if k.startswith("en")] + ["ribbon_ar"]
c = Image.new("RGBA", (W, H), (0, 0, 0, 0))
for n in order:
    c.alpha_composite(Image.open(f"{OUT}/{n}.png"), tuple(L[n][:2]))
c.save(f"{OUT}/full.png")

# Yako's waving arm on its own
J = json.load(open(f"{OUT}/layers.json"))
L = J["layers"]
im = Image.open(f"{OUT}/yako.png")
z = lambda x, y: (260 + x / 4, 180 + y / 4)
S = 4


def poly(pts):
    m = Image.new("L", (im.width * S, im.height * S), 0)
    ImageDraw.Draw(m).polygon([(x * S, y * S) for x, y in pts], fill=255)
    return m.resize(im.size, Image.LANCZOS)


arm = poly(
    [
        z(*p)
        for p in [
            (141, 580),
            (345, 385),
            (362, 130),
            (600, 40),
            (810, 180),
            (810, 390),
            (620, 580),
            (236, 822),
        ]
    ]
)
A = np.asarray(im).copy()
m = np.asarray(arm) / 255.0
body = A.copy()
body[..., 3] = (A[..., 3] * (1 - m)).astype("uint8")
hand = A.copy()
hand[..., 3] = (A[..., 3] * m).astype("uint8")
# a hidden bit of arm inside the sleeve so it can swing without a gap
stub = Image.new("RGBA", (im.width * S, im.height * S), (0, 0, 0, 0))
d = ImageDraw.Draw(stub)
P = [
    tuple(v * S for v in z(*p)) for p in [(160, 590), (60, 640), (120, 840), (236, 786)]
]
d.polygon(P, fill=(217, 136, 104, 255))
d.line([P[0], P[1]], fill=(74, 33, 26, 255), width=5 * S)
d.line([P[2], P[3]], fill=(74, 33, 26, 255), width=5 * S)
stub = stub.resize(im.size, Image.LANCZOS)
stub.alpha_composite(Image.fromarray(hand))
b = stub.getbbox()
stub.crop(b).save(f"{OUT}/yako_arm.png")
Image.fromarray(body).save(f"{OUT}/yako_body.png")
x, y = L["yako"][:2]
L["yako_arm"] = [x + b[0], y + b[1], x + b[2], y + b[3]]
L["yako_body"] = L["yako"]
J["arm_pivot"] = [x + z(150, 715)[0], y + z(150, 715)[1]]
json.dump(J, open(f"{OUT}/layers.json", "w"), indent=1)

# the gaps inside the Earth's ring are see-through
p = f"{OUT}/en8_globe.png"
a = np.asarray(Image.open(p)).copy()
w = (a[..., :3].min(2) > 190) & (a[..., 3] > 0)
l, n = nd.label(w)
for i in range(1, n + 1):
    m = l == i
    x = np.where(m)[1].mean()
    if m.sum() > 60 and (x < 50 or x > 245):
        g = nd.binary_dilation(m, iterations=2)
        d = np.clip((252 - a[..., :3].min(2).astype(float)) / 190, 0, 1)
        a[g, 3] = (255 * d[g]).astype("uint8")
        a[g & ~m, :3] = (74, 33, 26)
im = Image.fromarray(a)
im.save(p)

# the parts the app uses, smaller
for n in L:
    if n == "yako":
        continue
    im = Image.open(f"{OUT}/{n}.png")
    name = n.split("_", 1)[1].lower() if n.startswith("en") else n
    im.resize((round(im.width * 0.8), round(im.height * 0.8)), Image.LANCZOS).save(
        f"assets/intro/{name}.png"
    )
