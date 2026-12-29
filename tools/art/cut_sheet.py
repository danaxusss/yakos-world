#!/usr/bin/env python3
"""Cut art sheets into separate transparent PNGs.

Usage (from the repository root):
    python3 tools/art/cut_sheet.py                 # every sheet in tools/art/sheets.json
    python3 tools/art/cut_sheet.py sheet_coins ...  # only these

Sheets live in art/sheets/<name>.png (kept out of the app bundle). Each
entry of sheets.json names the output folder and the pictures row by row,
left to right. Figures on white become transparent stickers; coloured
panels keep their background and lose only the white around their
rounded corners. Row titles in dark teal are removed. Names in "flip" are
mirrored, and names starting with "-" are skipped (for example a pose drawn facing the wrong way). Optional
"row_edges" (pixel rows) cuts each band separately when figures touch
across rows; "max_px" shrinks each picture to fit that size (and runs pngquant if installed); "big_frac" sets how small a separate figure may be; "row_out" gives
each row its own output folder; "holes" names figures
whose enclosed page white (a basket handle, a ring) is see-through; "hole_at" does the
same only at the given points ({name: [[x, y], ...]}, as fractions of the picture), for figures that also have white shoes or eyes; "strict" names
figures with their own near-white parts (a sink), cut on pure white only;
"whole" (with "row_edges") keeps everything in a band as one picture; "titles": false keeps teal figures that look like titles; "join" (with
"row_edges") joins parts drawn above each other; "shadow" drops white
sticker borders and grey drop shadows; "sheet" names the
picture file when an entry reuses another sheet; "circle" cuts round stickers as clean discs that
keep their white die-cut rim ("rim": 0 for a disc without one);
"panels" cuts rounded square scenes by shape, so a white sink or a bright
window at the edge stays whole.
Needs Pillow, numpy and scipy.
"""

import json
import os
import shutil
import subprocess
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageOps
from scipy import ndimage as ndi

HERE = os.path.dirname(os.path.abspath(__file__))


def light_mask(im, shadow=False, floor=225):
    if shadow:
        # White die-cut borders and the soft grey shadow under them.
        return (im.min(2) >= 120) & ((im.max(2) - im.min(2)) <= 16)
    return (im.min(2) >= floor) & ((im.max(2) - im.min(2)) <= 40)


def remove_titles(im, fg):
    """Drop dark-teal title words (no brown outline around them)."""
    h, w = fg.shape
    teal = (im[..., 1] - im[..., 0] > 35) & (im[..., 2] - im[..., 0] > 35) & (im.max(2) < 150)
    brown = (im[..., 0] > im[..., 1] + 8) & (im.max(2) < 170)
    tl, _ = ndi.label(ndi.binary_dilation(teal, iterations=2))
    for k, sl in enumerate(ndi.find_objects(tl)):
        if sl[1].start > w * 0.25:
            continue
        blob = tl[sl] == k + 1
        y0, x0 = max(sl[0].start - 4, 0), max(sl[1].start - 4, 0)
        y1, x1 = sl[0].stop + 4, sl[1].stop + 4
        full = np.zeros((y1 - y0, x1 - x0), bool)
        full[sl[0].start - y0:sl[0].stop - y0, sl[1].start - x0:sl[1].stop - x0] = blob
        ring = ndi.binary_dilation(full, iterations=3) & ~full
        if (brown[y0:y1, x0:x1] & ring).sum() < 0.03 * ring.sum():
            fg[sl] &= ~ndi.binary_dilation(blob, iterations=2)


def join_columns(big):
    """Join figures drawn above each other (a leaf over a snail) in one band."""
    out = []
    for b in sorted(big, key=lambda b: b["bb"][0]):
        if out and b["bb"][0] < (out[-1]["bb"][0] + out[-1]["bb"][2]) / 2:
            a = out[-1]
            a["ids"] += b["ids"]
            p, q = a["bb"], b["bb"]
            a["bb"] = [min(p[0], q[0]), min(p[1], q[1]), max(p[2], q[2]), max(p[3], q[3])]
        else:
            out.append(b)
    return out


def figures(im, big_frac=0.06, titles=True, shadow=False):
    fg = ~light_mask(im, shadow)
    if titles:
        remove_titles(im, fg)
    s = max(im.shape[:2]) / 1400
    lab, _ = ndi.label(ndi.binary_dilation(fg, iterations=max(1, int(3 * s))))
    items = []
    for k, sl in enumerate(ndi.find_objects(lab)):
        area = (fg[sl] & (lab[sl] == k + 1)).sum()
        if area >= 30 * s * s:
            items.append({"bb": [sl[1].start, sl[0].start, sl[1].stop, sl[0].stop],
                          "ids": [k + 1], "area": area})
    big_area = max(i["area"] for i in items) * big_frac
    big = [i for i in items if i["area"] >= big_area]
    small = [i for i in items if i["area"] < big_area]

    def dist(b, q):
        cx, cy = (q[0] + q[2]) / 2, (q[1] + q[3]) / 2
        return max(b[0] - cx, 0, cx - b[2]) + max(b[1] - cy, 0, cy - b[3])

    for q in small:
        best = min(big, key=lambda b: dist(b["bb"], q["bb"]))
        if dist(best["bb"], q["bb"]) < 45 * s:
            best["ids"] += q["ids"]
            b, r = best["bb"], q["bb"]
            best["bb"] = [min(b[0], r[0]), min(b[1], r[1]), max(b[2], r[2]), max(b[3], r[3])]
    return big, lab, fg


def join_all(big):
    """Join everything in a band: two children and what they hold."""
    boxes = np.array([b["bb"] for b in big])
    return [{"bb": [int(v) for v in (*boxes[:, :2].min(0), *boxes[:, 2:].max(0))],
             "ids": [k for b in big for k in b["ids"]],
             "area": sum(b["area"] for b in big)}]


def rows_of(big, expected):
    heights = sorted(b["bb"][3] - b["bb"][1] for b in big)
    gap = heights[len(heights) // 2] * 0.45
    big = sorted(big, key=lambda b: (b["bb"][1] + b["bb"][3]) / 2)
    rows = []
    for b in big:
        cy = (b["bb"][1] + b["bb"][3]) / 2
        if rows and abs(cy - rows[-1]["cy"]) < gap:
            rows[-1]["items"].append(b)
        else:
            rows.append({"cy": cy, "items": [b]})
    counts = [len(r["items"]) for r in rows]
    if counts != expected:
        raise SystemExit(f"found rows {counts}, expected {expected}")
    return [sorted(r["items"], key=lambda b: b["bb"][0]) for r in rows]


def save_circle(im, item, path, max_px=None, rim=0.035):
    """A round sticker: the disc around the figure, white rim included."""
    x0, y0, x1, y1 = item["bb"]
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    r = max(x1 - x0, y1 - y0) / 2 * (1 + rim)
    h, w = im.shape[:2]
    bx0, by0 = int(max(cx - r - 2, 0)), int(max(cy - r - 2, 0))
    bx1, by1 = int(min(cx + r + 3, w)), int(min(cy + r + 3, h))
    crop = im[by0:by1, bx0:bx1].astype(np.uint8)
    yy, xx = np.mgrid[by0:by1, bx0:bx1]
    d = np.hypot(xx + 0.5 - cx, yy + 0.5 - cy)
    alpha = (np.clip(r - d + 0.5, 0, 1) * 255).astype(np.uint8)
    out = Image.fromarray(np.dstack([crop, alpha]), "RGBA")
    if max_px and max(out.size) > max_px:
        out.thumbnail((max_px, max_px), Image.LANCZOS)
    out.save(path, optimize=True)
    if max_px and shutil.which("pngquant"):
        subprocess.run(["pngquant", "256", "--speed", "1", "--force", "--ext", ".png", path],
                       check=False)


def save_panel(im, item, path, max_px=None, radius=0.072, inset=8):
    """A rounded scene panel: everything inside its corners is kept."""
    x0, y0, x1, y1 = item["bb"]
    x0, y0, x1, y1 = x0 + inset, y0 + inset, x1 - inset, y1 - inset
    w, h = x1 - x0, y1 - y0
    mask = Image.new("L", (w * 4, h * 4), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, w * 4 - 1, h * 4 - 1), radius * w * 4, fill=255)
    out = Image.fromarray(im[y0:y1, x0:x1].astype(np.uint8), "RGB").convert("RGBA")
    out.putalpha(mask.resize((w, h), Image.LANCZOS))
    if max_px and max(out.size) > max_px:
        out.thumbnail((max_px, max_px), Image.LANCZOS)
    out.save(path, optimize=True)
    if max_px and shutil.which("pngquant"):
        subprocess.run(["pngquant", "256", "--speed", "1", "--force", "--ext", ".png", path],
                       check=False)


def save(im, lab, item, path, flip, max_px=None, holes=False, shadow=False,
         hole_at=(), strict=False):
    h, w = im.shape[:2]
    pad = 6
    x0, y0, x1, y1 = item["bb"]
    x0, y0, x1, y1 = max(x0 - pad, 0), max(y0 - pad, 0), min(x1 + pad, w), min(y1 + pad, h)
    own = np.isin(lab[y0:y1, x0:x1], item["ids"])
    crop = im[y0:y1, x0:x1]
    cl, _ = ndi.label(light_mask(crop, shadow, 250 if strict else 225) | ~own)
    border = set(np.unique(np.concatenate([cl[0], cl[-1], cl[:, 0], cl[:, -1]]))) - {0}
    bg = np.isin(cl, list(border))
    if holes:
        # Page white seen through a handle or a ring.
        hl, n = ndi.label(crop.min(2) >= 246)
        sizes = np.bincount(hl.ravel())
        for k in range(1, n + 1):
            if sizes[k] >= 0.002 * hl.size:
                bg |= hl == k
    if hole_at:
        # Points are measured on the picture trimmed to its figure.
        ys, xs = np.where(~bg)
        hl, _ = ndi.label(light_mask(crop))
        for fx, fy in hole_at:
            px = int(xs.min() + fx * (xs.max() - xs.min()))
            py = int(ys.min() + fy * (ys.max() - ys.min()))
            near = hl[max(py - 8, 0):py + 9, max(px - 8, 0):px + 9]
            near = near[near > 0]
            if not near.size:
                raise SystemExit(f"{path}: no white at {fx}, {fy}")
            bg |= hl == np.bincount(near).argmax()
    alpha = np.where(bg, 0, 255).astype(float)
    edge = (~bg) & ndi.binary_dilation(bg, iterations=2)
    alpha[edge] = (np.clip((255 - crop.min(2)) / 55, 0, 1) * 255)[edge]
    alpha[edge & ~own] = 0
    rgba = np.dstack([crop.astype(np.uint8), alpha.astype(np.uint8)])
    ys, xs = np.where(rgba[..., 3] > 0)
    rgba = rgba[max(ys.min() - 2, 0):ys.max() + 3, max(xs.min() - 2, 0):xs.max() + 3]
    out = Image.fromarray(rgba, "RGBA")
    if flip:
        out = ImageOps.mirror(out)
    if max_px and max(out.size) > max_px:
        out.thumbnail((max_px, max_px), Image.LANCZOS)
    out.save(path, optimize=True)
    if max_px and shutil.which("pngquant"):
        # Shrink the file about 3x with a 256-colour palette and smooth alpha.
        subprocess.run(["pngquant", "256", "--speed", "1", "--force", "--ext", ".png", path],
                       check=False)


def cut(name, spec):
    name = spec.get("sheet", name)
    src = os.path.join("art", "sheets", f"{name}.png")
    if not os.path.exists(src):
        # Big 4K sheets are kept as high-quality JPEGs to keep the repo small.
        src = os.path.join("art", "sheets", f"{name}.jpg")
    im = np.array(Image.open(src).convert("RGB")).astype(int)
    os.makedirs(spec["out"], exist_ok=True)
    frac = spec.get("big_frac", 0.06)
    titles = spec.get("titles", True)
    shadow = spec.get("shadow", False)
    if "row_edges" in spec:
        # Figures that touch across rows: cut each horizontal band on its own.
        edges = spec["row_edges"]
        bands = []
        for (y0, y1), names in zip(zip(edges, edges[1:]), spec["rows"]):
            sub = im[y0:y1]
            big, lab, _ = figures(sub, frac, titles, shadow)
            if spec.get("join"):
                big = join_columns(big)
            if spec.get("whole"):
                big = join_all(big)
            bands.append((sub, lab, rows_of(big, [len(names)])[0], names))
    else:
        big, lab, _ = figures(im, frac, titles, shadow)
        rows = rows_of(big, [len(r) for r in spec["rows"]])
        bands = [(im, lab, items, names) for items, names in zip(rows, spec["rows"])]
    outs = spec.get("row_out", [spec["out"]] * len(bands))
    for (sub, lab, items, names), out in zip(bands, outs):
        os.makedirs(out, exist_ok=True)
        for item, pic in zip(items, names):
            if pic.startswith("-"):
                continue  # a panel on the sheet that the app does not use
            if spec.get("panels"):
                save_panel(sub, item, os.path.join(out, f"{pic}.png"), spec.get("max_px"))
                continue
            if spec.get("circle"):
                save_circle(sub, item, os.path.join(out, f"{pic}.png"), spec.get("max_px"),
                            spec.get("rim", 0.035))
                continue
            save(sub, lab, item, os.path.join(out, f"{pic}.png"),
                 pic in spec.get("flip", []), spec.get("max_px"),
                 pic in spec.get("holes", []), shadow,
                 spec.get("hole_at", {}).get(pic, ()), pic in spec.get("strict", []))
    print(f"{name}: {sum(len(r) for r in spec['rows'])} pictures -> {spec['out']}")


def main():
    with open(os.path.join(HERE, "sheets.json")) as f:
        sheets = json.load(f)
    for name in sys.argv[1:] or sheets:
        cut(name, sheets[name])


if __name__ == "__main__":
    main()
