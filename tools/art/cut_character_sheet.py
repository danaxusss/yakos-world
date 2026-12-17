#!/usr/bin/env python3
"""Cut a character sheet laid out like Yako's into separate transparent PNGs.

Usage:
    python3 tools/art/cut_character_sheet.py <sheet.png> <out_dir> <values names...>

The sheet has six rows: turnaround (5), expressions (9), action poses (8),
learning poses (4), values (6) and app pieces (1: the round avatar). Row
titles are removed by colour (dark teal). Pass the six values names in
order, left to right. Works at any sheet size.
"""

import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ROWS = [
    ["turnaround_front", "turnaround_three_quarter_left", "turnaround_side_left",
     "turnaround_three_quarter_right", "turnaround_back"],
    ["expression_happy", "expression_laughing", "expression_surprised",
     "expression_thinking", "expression_curious", "expression_proud",
     "expression_thumbs_up", "expression_sleepy", "expression_sad"],
    ["pose_waving", "pose_pointing", "pose_jumping", "pose_clapping",
     "pose_thumbs_up", "pose_high_five", "pose_running", "pose_walking"],
    ["learning_reading", "learning_drawing", "learning_counting", "learning_listening"],
    None,  # values: from the command line
    ["app_avatar"],
]


def main():
    src, out, values = sys.argv[1], sys.argv[2], sys.argv[3:]
    rows = [r if r is not None else values for r in ROWS]
    assert len(values) == 6, "pass six values names"
    os.makedirs(out, exist_ok=True)
    rgb = np.array(Image.open(src).convert("RGB"))
    im = rgb.astype(int)
    h, w = im.shape[:2]
    s = w / 1122  # tuned on 1122 px wide sheets
    light = (im.min(2) >= 225) & ((im.max(2) - im.min(2)) <= 40)
    fg = ~light
    # Remove row titles: components that are almost all dark teal.
    teal = (im[..., 1] - im[..., 0] > 35) & (im[..., 2] - im[..., 0] > 35) & (im.max(2) < 150)
    # Title letters are dark teal on white; teal clothes sit inside brown
    # outlines. Drop teal blobs whose surroundings have no outline colour.
    brown = (im[..., 0] > im[..., 1] + 8) & (im.max(2) < 170)
    tl, _ = ndi.label(ndi.binary_dilation(teal, iterations=max(1, int(2 * s))))
    for k, sl in enumerate(ndi.find_objects(tl)):
        if sl[1].start > w * 0.3:
            continue
        y0, x0 = max(sl[0].start - 4, 0), max(sl[1].start - 4, 0)
        y1, x1 = sl[0].stop + 4, sl[1].stop + 4
        blob = np.zeros(fg.shape, bool)
        blob[sl] = tl[sl] == k + 1
        ring = ndi.binary_dilation(blob[y0:y1, x0:x1], iterations=3) & ~blob[y0:y1, x0:x1]
        if (brown[y0:y1, x0:x1] & ring).sum() < 0.03 * ring.sum():
            fg[sl] &= ~ndi.binary_dilation(blob[sl], iterations=2)
    # Figures: components, small bits (sparkles, motion lines) join the nearest figure.
    lab, n = ndi.label(ndi.binary_dilation(fg, iterations=max(1, int(4 * s))))
    figs = []
    small = []
    for k, sl in enumerate(ndi.find_objects(lab)):
        area = (fg[sl] & (lab[sl] == k + 1)).sum()
        bb = [sl[1].start, sl[0].start, sl[1].stop, sl[0].stop]
        if area < 40 * s * s:
            continue
        (figs if area > 2500 * s * s else small).append({"bb": bb, "ids": [k + 1]})

    def dist(b, sm):
        cx, cy = (sm[0] + sm[2]) / 2, (sm[1] + sm[3]) / 2
        return max(b[0] - cx, 0, cx - b[2]) + max(b[1] - cy, 0, cy - b[3])

    for sm in small:
        best = min(figs, key=lambda b: dist(b["bb"], sm["bb"]))
        if dist(best["bb"], sm["bb"]) < 60 * s:
            best["ids"] += sm["ids"]
            b, q = best["bb"], sm["bb"]
            best["bb"] = [min(b[0], q[0]), min(b[1], q[1]), max(b[2], q[2]), max(b[3], q[3])]
    # Group into rows by vertical centre, top to bottom.
    figs.sort(key=lambda f: (f["bb"][1] + f["bb"][3]) / 2)
    groups = []
    for f in figs:
        cy = (f["bb"][1] + f["bb"][3]) / 2
        if groups and abs(cy - groups[-1]["cy"]) < 70 * s:
            groups[-1]["items"].append(f)
        else:
            groups.append({"cy": cy, "items": [f]})
    counts = [len(g["items"]) for g in groups]
    assert counts == [len(r) for r in rows], counts
    for g, names in zip(groups, rows):
        for f, name in zip(sorted(g["items"], key=lambda f: f["bb"][0]), names):
            save(im, lab, f, name, out, s)


def save(im, lab, f, name, out, s):
    pad = int(8 * s)
    x0, y0, x1, y1 = f["bb"]
    x0, y0 = max(x0 - pad, 0), max(y0 - pad, 0)
    x1, y1 = min(x1 + pad, im.shape[1]), min(y1 + pad, im.shape[0])
    own = np.isin(lab[y0:y1, x0:x1], f["ids"])
    crop = im[y0:y1, x0:x1]
    light = (crop.min(2) >= 225) & ((crop.max(2) - crop.min(2)) <= 40)
    cl, _ = ndi.label(light | ~own)
    border = set(np.unique(np.concatenate([cl[0], cl[-1], cl[:, 0], cl[:, -1]]))) - {0}
    bg = np.isin(cl, list(border))
    alpha = np.where(bg, 0, 255).astype(float)
    edge = (~bg) & ndi.binary_dilation(bg, iterations=2)
    soft = np.clip((255 - crop.min(2)) / 55, 0, 1) * 255
    alpha[edge] = soft[edge]
    alpha[edge & ~own] = 0
    rgba = np.dstack([crop.astype(np.uint8), alpha.astype(np.uint8)])
    ys, xs = np.where(rgba[..., 3] > 0)
    rgba = rgba[max(ys.min() - 2, 0):ys.max() + 3, max(xs.min() - 2, 0):xs.max() + 3]
    Image.fromarray(rgba, "RGBA").save(os.path.join(out, f"{name}.png"), optimize=True)
    print(name, rgba.shape[1], "x", rgba.shape[0])


if __name__ == "__main__":
    main()
