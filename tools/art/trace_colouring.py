#!/usr/bin/env python3
"""Turns black-on-white line drawings into tap-to-fill colouring pages.

    python3 tools/art/trace_colouring.py            # every page in the spec
    python3 tools/art/trace_colouring.py camel owl  # only these

Reads art/colouring/<id>.png and tools/art/colouring.json, and writes
assets/content/colouring/pages.json: per page, the ink as one vector path and
each closed white area as a region that reaches under the ink, so no white
edge shows. Areas too small for a child's finger are joined with their
look-alikes (all the sprinkles fill together) or stay white (eye sparkles).

Needs Pillow, numpy, scipy and potracer.
"""

import json
import sys
from multiprocessing import Pool
from pathlib import Path

import numpy as np
import potrace
from PIL import Image, ImageDraw
from scipy import ndimage as ndi

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art/colouring"
SPEC = ROOT / "tools/art/colouring.json"
OUT = ROOT / "assets/content/colouring/pages.json"

WORK = 1200  # pixels; the page is 100 units
MARGIN = 4  # units of white around the drawing
SPECK = 0.0002  # of the page: smaller areas stay white
# Per level: areas smaller than this part of the page are grouped, and how
# far apart (in units) grouped areas may be. Older children tap smaller parts.
SMALL = {1: 0.006, 2: 0.006, 3: 0.0015}
LINK = {1: 14, 2: 14, 3: 6}


def load(path):
    grey = np.asarray(Image.open(path).convert("L"))
    ink = ndi.binary_opening(grey < 128, np.ones((2, 2)))
    ys, xs = np.nonzero(ink)
    pad = 3
    box = (
        max(xs.min() - pad, 0),
        max(ys.min() - pad, 0),
        min(xs.max() + pad, grey.shape[1]),
        min(ys.max() + pad, grey.shape[0]),
    )
    image = Image.fromarray(grey).crop(box)
    room = WORK * (1 - 2 * MARGIN / 100)
    scale = room / max(image.size)
    image = image.resize(
        (round(image.width * scale), round(image.height * scale)), Image.LANCZOS
    )
    page = Image.new("L", (WORK, WORK), 255)
    page.paste(image, ((WORK - image.width) // 2, (WORK - image.height) // 2))
    ink = np.asarray(page) < 128
    labels, n = ndi.label(ink, np.ones((3, 3)))
    sizes = ndi.sum(ink, labels, range(1, n + 1))
    return np.isin(labels, 1 + np.nonzero(sizes > 60)[0])


def svg(mask, size, tolerance):
    """Potrace outline as an SVG path (even-odd) in page units."""
    # Smooth and shrink first: fewer curves, smaller file.
    soft = ndi.gaussian_filter(mask.astype(np.float32), WORK / size / 2)
    small = Image.fromarray(soft).resize((size, size), Image.BOX)
    mask = np.asarray(small) < 0.5  # potracer reads dark as ink
    k = 100 / size
    out = []
    p = lambda v: f"{v.x * k:.1f} {v.y * k:.1f}"
    for curve in potrace.Bitmap(mask).trace(
        turdsize=6, alphamax=1.1, opttolerance=tolerance
    ):
        out.append(f"M{p(curve.start_point)}")
        for s in curve.segments:
            if s.is_corner:
                out.append(f"L{p(s.c)}L{p(s.end_point)}")
            else:
                out.append(f"C{p(s.c1)} {p(s.c2)} {p(s.end_point)}")
        out.append("Z")
    return "".join(out)


def group(small, areas, labels, link):
    """Joins small areas that look alike and lie close together."""
    centres = dict(zip(small, ndi.center_of_mass(labels > 0, labels, small)))
    groups = []
    for i in small:
        near = [
            g
            for g in groups
            if any(
                max(areas[i], areas[j]) < 2.5 * min(areas[i], areas[j])
                and np.hypot(*np.subtract(centres[i], centres[j])) * 100 / WORK < link
                for j in g
            )
        ]
        groups = [g for g in groups if g not in near] + [sum(near, [i])]
    return groups


def trace(page):
    ink = load(SRC / f"{page['id']}.png")
    # `lines` close gaps in the drawing: [x1, y1, x2, y2] in page units, and
    # the line width if it is not a thin one.
    # `white` points mark areas that are holes, not parts of the picture.
    k = WORK / 100
    drawn = Image.fromarray(ink)
    for line in page.get("lines", []):
        *ends, width = line if len(line) == 5 else (*line, 0.9)
        ImageDraw.Draw(drawn).line([v * k for v in ends], 1, round(width * k))
    ink = np.asarray(drawn)
    labels, n = ndi.label(~ink)
    paper = set(np.unique(np.r_[labels[0], labels[-1], labels[:, 0], labels[:, -1]]))
    for x, y in page.get("white", []):
        paper.add(labels[int(y * k), int(x * k)])
    areas = np.bincount(labels.ravel()) / WORK**2
    parts = [i for i in range(1, n + 1) if i not in paper and areas[i] > SPECK]
    limit = SMALL[page["level"]]
    big = [[i] for i in parts if areas[i] >= limit]
    small = [i for i in parts if areas[i] < limit]
    # A small area only counts when its group is big enough to tap.
    groups = big + [
        g
        for g in group(small, areas, labels, LINK[page["level"]])
        if sum(areas[g]) > limit / 6
    ]
    groups.sort(key=lambda g: -sum(areas[g]))
    # Every ink pixel goes to its nearest area; regions grow half the line.
    known = np.zeros(n + 1, int)
    for r, g in enumerate(groups, 1):
        known[g] = r
    region = known[labels]
    away, (iy, ix) = ndi.distance_transform_edt(ink, return_indices=True)
    grown = np.where(ink & (away < 9), region[iy, ix], region)
    return {
        "id": page["id"],
        "level": page["level"],
        "ink": svg(ink, 800, 0.8),
        "regions": [svg(grown == r, 300, 0.6) for r in range(1, len(groups) + 1)],
    }


def main():
    spec = json.loads(SPEC.read_text())["pages"]
    done = {}
    if OUT.exists():
        done = {p["id"]: p for p in json.loads(OUT.read_text())["pages"]}
    wanted = sys.argv[1:] or [p["id"] for p in spec]
    with Pool() as pool:
        for page in pool.imap(trace, [p for p in spec if p["id"] in wanted]):
            done[page["id"]] = page
            print(page["id"], len(page["regions"]))
    rows = [json.dumps(done[p["id"]], separators=(",", ":")) for p in spec]
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text('{"id":"colouring","pages":[\n' + ",\n".join(rows) + "\n]}\n")
    print(f"{OUT.stat().st_size // 1024} KB")


if __name__ == "__main__":
    main()
