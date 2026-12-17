"""Small SVG drawing kit for Yako's World pictures.

Every picture is drawn on a 512 x 512 canvas in the Yako style: bold dark
brown outlines, flat friendly colours, a soft highlight, big shiny eyes.
Limbs are drawn as thick round-capped strokes on top of a wider outline
stroke, so a pose is just a list of joints.
"""

OUT = "#3B2A20"  # outline
OW = 9  # outline width

SKIN = "#D99A62"
SKIN_SH = "#C27F4B"
HAIR = "#3A2418"
TEAL = "#17A090"
TEAL_SH = "#0F7E72"
STAR = "#F6C833"
NAVY = "#2B3550"
ROBE = "#F3EDDC"
ROBE_SH = "#DCD3BC"
CHEEK = "#F08C7A"
WATER = "#6FC7EA"
WATER_LT = "#BFE9F7"
WHITE = "#FFFFFF"


def svg(*parts, size=512):
    body = "\n".join(parts)
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" '
        f'viewBox="0 0 512 512">\n{body}\n</svg>\n'
    )


def _a(**attrs):
    out = []
    for k, v in attrs.items():
        if v is None:
            continue
        out.append(f'{k.replace("_", "-")}="{v}"')
    return " ".join(out)


def ellipse(cx, cy, rx, ry, fill, stroke=OUT, sw=OW, extra=""):
    return f'<ellipse {_a(cx=cx, cy=cy, rx=rx, ry=ry, fill=fill, stroke=stroke if stroke else "none", stroke_width=sw)} {extra}/>'


def circle(cx, cy, r, fill, stroke=OUT, sw=OW, extra=""):
    return f'<circle {_a(cx=cx, cy=cy, r=r, fill=fill, stroke=stroke if stroke else "none", stroke_width=sw)} {extra}/>'


def path(d, fill, stroke=OUT, sw=OW, extra=""):
    return f'<path {_a(d=d, fill=fill, stroke=stroke if stroke else "none", stroke_width=sw, stroke_linejoin="round", stroke_linecap="round")} {extra}/>'


def rect(x, y, w, h, rx, fill, stroke=OUT, sw=OW, extra=""):
    return f'<rect {_a(x=x, y=y, width=w, height=h, rx=rx, fill=fill, stroke=stroke if stroke else "none", stroke_width=sw)} {extra}/>'


def poly(points):
    return "M " + " L ".join(f"{x} {y}" for x, y in points)


def limb(points, width, color):
    """A round-capped thick stroke with an outline: arms, legs, tails."""
    d = poly(points)
    return (
        f'<path d="{d}" fill="none" stroke="{OUT}" stroke-width="{width + 2 * OW}" '
        f'stroke-linecap="round" stroke-linejoin="round"/>'
        f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{width}" '
        f'stroke-linecap="round" stroke-linejoin="round"/>'
    )


def curve_limb(d, width, color):
    return (
        f'<path d="{d}" fill="none" stroke="{OUT}" stroke-width="{width + 2 * OW}" '
        f'stroke-linecap="round" stroke-linejoin="round"/>'
        f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{width}" '
        f'stroke-linecap="round" stroke-linejoin="round"/>'
    )


def shadow(cx=256, cy=470, rx=150, ry=18):
    return f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="#000000" opacity="0.10"/>'


def eye(x, y, s=1.0, look=(0, 0)):
    dx, dy = look
    return (
        f'<ellipse cx="{x}" cy="{y}" rx="{11 * s}" ry="{14 * s}" fill="{OUT}"/>'
        f'<circle cx="{x - 3 * s + dx}" cy="{y - 5 * s + dy}" r="{4.5 * s}" fill="#FFFFFF"/>'
        f'<circle cx="{x + 4 * s + dx}" cy="{y + 5 * s + dy}" r="{2 * s}" fill="#FFFFFF"/>'
    )


def happy_eye(x, y, s=1.0):
    """A closed, smiling eye (an upside-down U)."""
    return path(
        f"M {x - 11 * s} {y + 4 * s} Q {x} {y - 12 * s} {x + 11 * s} {y + 4 * s}",
        "none",
        sw=6 * s,
    )


def cheeks(x1, x2, y, r=11, opacity=0.55):
    return (
        f'<ellipse cx="{x1}" cy="{y}" rx="{r * 1.3}" ry="{r}" fill="{CHEEK}" opacity="{opacity}"/>'
        f'<ellipse cx="{x2}" cy="{y}" rx="{r * 1.3}" ry="{r}" fill="{CHEEK}" opacity="{opacity}"/>'
    )


def smile(x, y, w=22, open_=False, sw=6):
    if open_:
        return path(
            f"M {x - w} {y} Q {x} {y + w * 1.3} {x + w} {y} Z",
            "#8E3B2E",
            sw=sw,
        ) + path(f"M {x - w * 0.5} {y + w * 0.62} Q {x} {y + w * 0.35} {x + w * 0.5} {y + w * 0.62}", "none", stroke="#E8746B", sw=sw * 0.9)
    return path(f"M {x - w} {y} Q {x} {y + w * 0.9} {x + w} {y}", "none", sw=sw)


def shine(cx, cy, rx, ry, rot=-30, opacity=0.35):
    return (
        f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="#FFFFFF" '
        f'opacity="{opacity}" transform="rotate({rot} {cx} {cy})"/>'
    )


def star(cx, cy, r, fill=STAR, stroke=OUT, sw=5):
    import math

    pts = []
    for i in range(10):
        a = -math.pi / 2 + i * math.pi / 5
        rr = r if i % 2 == 0 else r * 0.45
        pts.append((round(cx + rr * math.cos(a), 1), round(cy + rr * math.sin(a), 1)))
    return path(poly(pts) + " Z", fill, stroke=stroke, sw=sw)


def drops(points, s=1.0):
    """Little water drops."""
    out = []
    for x, y in points:
        out.append(
            path(
                f"M {x} {y - 16 * s} Q {x + 11 * s} {y} {x} {y + 8 * s} Q {x - 11 * s} {y} {x} {y - 16 * s} Z",
                WATER,
                sw=4,
            )
        )
    return "".join(out)


def sparkle(x, y, s=1.0, color=STAR):
    return path(
        f"M {x} {y - 18 * s} Q {x + 3 * s} {y - 3 * s} {x + 18 * s} {y} Q {x + 3 * s} {y + 3 * s} {x} {y + 18 * s} "
        f"Q {x - 3 * s} {y + 3 * s} {x - 18 * s} {y} Q {x - 3 * s} {y - 3 * s} {x} {y - 18 * s} Z",
        color,
        sw=4,
    )


def hand(x, y, r=22, color=SKIN):
    """A round cartoon hand."""
    return circle(x, y, r, color)


# --- Yako (the child) --------------------------------------------------

def curls(cx, cy, r, count=9, spread=200, start=-190, rr=0.34):
    import math

    out = []
    for i in range(count):
        a = math.radians(start + spread * i / (count - 1))
        out.append(circle(round(cx + r * math.cos(a), 1), round(cy + r * math.sin(a), 1), round(r * rr, 1), HAIR, sw=5))
    return "".join(out)


def head_front(cx, cy, r=78, mood="happy", cap=False, eyes_closed=False):
    """Yako's head from the front."""
    parts = [
        circle(cx - r * 0.98, cy + r * 0.12, r * 0.22, SKIN),
        circle(cx + r * 0.98, cy + r * 0.12, r * 0.22, SKIN),
        circle(cx, cy, r, SKIN),
    ]
    if cap:
        parts.append(path(
            f"M {cx - r * 0.86} {cy - r * 0.35} Q {cx - r * 0.9} {cy - r * 1.12} {cx} {cy - r * 1.12} "
            f"Q {cx + r * 0.9} {cy - r * 1.12} {cx + r * 0.86} {cy - r * 0.35} Q {cx} {cy - r * 0.55} {cx - r * 0.86} {cy - r * 0.35} Z",
            ROBE,
        ))
        parts.append(path(f"M {cx - r * 0.6} {cy - r * 0.75} Q {cx} {cy - r * 0.9} {cx + r * 0.6} {cy - r * 0.75}", "none", stroke=ROBE_SH, sw=5))
    else:
        parts.append(path(
            f"M {cx - r * 0.95} {cy - r * 0.05} Q {cx - r * 1.05} {cy - r * 1.05} {cx} {cy - r * 1.02} "
            f"Q {cx + r * 1.05} {cy - r * 1.05} {cx + r * 0.95} {cy - r * 0.05} Q {cx + r * 0.7} {cy - r * 0.55} {cx} {cy - r * 0.5} "
            f"Q {cx - r * 0.7} {cy - r * 0.55} {cx - r * 0.95} {cy - r * 0.05} Z",
            HAIR,
        ))
        parts.append(curls(cx, cy - r * 0.38, r * 0.72, count=9, spread=200, start=-190, rr=0.36))
    ey = cy + r * 0.08
    if eyes_closed or mood == "calm":
        parts.append(happy_eye(cx - r * 0.36, ey, 1.0))
        parts.append(happy_eye(cx + r * 0.36, ey, 1.0))
    else:
        parts.append(eye(cx - r * 0.36, ey, 1.1))
        parts.append(eye(cx + r * 0.36, ey, 1.1))
    parts.append(cheeks(cx - r * 0.6, cx + r * 0.6, cy + r * 0.4, r=r * 0.13))
    parts.append(smile(cx, cy + r * 0.42, w=r * 0.26, open_=(mood == "happy")))
    return "".join(parts)


def head_side(cx, cy, r=70, facing=1, cap=False, closed=False):
    """Yako's head in profile; facing=1 looks right, -1 looks left."""
    f = facing
    parts = [
        circle(cx, cy, r, SKIN),
        # nose bump
        path(f"M {cx + f * r * 0.9} {cy - r * 0.05} Q {cx + f * r * 1.18} {cy + r * 0.12} {cx + f * r * 0.92} {cy + r * 0.28}", SKIN, sw=OW),
    ]
    if cap:
        parts.append(path(
            f"M {cx - r * 0.95} {cy - r * 0.2} Q {cx - r * 0.9} {cy - r * 1.12} {cx} {cy - r * 1.1} "
            f"Q {cx + r * 0.9} {cy - r * 1.12} {cx + r * 0.95} {cy - r * 0.2} Q {cx} {cy - r * 0.48} {cx - r * 0.95} {cy - r * 0.2} Z",
            ROBE,
        ))
    else:
        parts.append(path(
            f"M {cx + f * r * 0.7} {cy - r * 0.6} Q {cx} {cy - r * 1.25} {cx - f * r * 0.95} {cy - r * 0.35} "
            f"Q {cx - f * r * 1.05} {cy + r * 0.3} {cx - f * r * 0.55} {cy + r * 0.25} Q {cx - f * r * 0.35} {cy - r * 0.3} {cx + f * r * 0.7} {cy - r * 0.6} Z",
            HAIR,
        ))
        parts.append(curls(cx - f * r * 0.1, cy - r * 0.35, r * 0.68, count=7, spread=170, start=-170 if f > 0 else -180, rr=0.34))
    ex = cx + f * r * 0.5
    ey = cy + r * 0.02
    if closed:
        parts.append(happy_eye(ex, ey, 0.9))
    else:
        parts.append(eye(ex, ey, 1.0))
    parts.append(f'<ellipse cx="{cx + f * r * 0.32}" cy="{cy + r * 0.42}" rx="{r * 0.17}" ry="{r * 0.12}" fill="{CHEEK}" opacity="0.55"/>')
    parts.append(path(f"M {cx + f * r * 0.55} {cy + r * 0.5} Q {cx + f * r * 0.72} {cy + r * 0.62} {cx + f * r * 0.86} {cy + r * 0.5}", "none", sw=5))
    return "".join(parts)


def torso_tee(cx, top, w=150, h=135, color=TEAL, with_star=True):
    x = cx - w / 2
    out = path(
        f"M {x + 18} {top} Q {cx} {top + 18} {x + w - 18} {top} L {x + w} {top + 30} L {x + w - 8} {top + h} "
        f"Q {cx} {top + h + 10} {x + 8} {top + h} L {x} {top + 30} Z",
        color,
    )
    if with_star:
        out += star(cx, top + h * 0.45, 24)
    return out


def mitten(x, y, angle=0, s=1.0, color=SKIN, thumb=1, fingers=True):
    """A cartoon open hand. Points up at angle 0; thumb on the side of
    [thumb] (1 = right, -1 = left). Rotated by [angle] degrees."""
    t = thumb
    body = (
        f'<path d="M -30 34 Q -40 -30 -26 -52 Q 0 -70 26 -52 Q 40 -30 30 34 Q 0 48 -30 34 Z" '
        f'fill="{color}" stroke="{OUT}" stroke-width="{OW / s}" stroke-linejoin="round"/>'
        f'<path d="M {t * 26} 12 Q {t * 58} -6 {t * 52} -26 Q {t * 44} -34 {t * 24} -14" '
        f'fill="{color}" stroke="{OUT}" stroke-width="{OW / s}" stroke-linejoin="round" stroke-linecap="round"/>'
    )
    if fingers:
        body += (
            f'<path d="M -10 -58 L -10 -30 M 10 -58 L 10 -30" fill="none" stroke="{OUT}" '
            f'stroke-width="{5 / s}" stroke-linecap="round"/>'
        )
    return f'<g transform="translate({x} {y}) rotate({angle}) scale({s})">{body}</g>'


def sleeve_arm(points, color=TEAL, skin=SKIN, width=40, sleeve_frac=0.45):
    """An arm from shoulder through points; the first part in a sleeve."""
    import math

    (x0, y0), (x1, y1) = points[0], points[-1]
    total = sum(math.dist(points[i], points[i + 1]) for i in range(len(points) - 1))
    # sleeve: first sleeve_frac of the first segment
    sx = x0 + (points[1][0] - x0) * sleeve_frac
    sy = y0 + (points[1][1] - y0) * sleeve_frac
    return limb(points, width, skin) + limb([(x0, y0), (sx, sy)], width + 10, color)


def sneaker(x, y, s=1.0, facing=1):
    f = facing
    return (
        f'<g transform="translate({x} {y}) scale({f * s} {s})">'
        + path("M -70 20 L -70 -25 Q -60 -60 -20 -55 L 0 -30 Q 50 -20 75 0 Q 85 20 70 25 Z", "#FFFFFF")
        + path("M -72 15 L 78 15", "none", stroke="#C9CED6", sw=8)
        + path("M -30 -40 L -5 -20 M -40 -30 L -15 -12", "none", stroke=TEAL, sw=6)
        + "</g>"
    )


def water_stream(x, top, bottom, w=26):
    return (
        path(f"M {x - w / 2} {top} Q {x - w / 2 - 4} {(top + bottom) / 2} {x - w / 2 + 2} {bottom} "
             f"L {x + w / 2 - 2} {bottom} Q {x + w / 2 + 4} {(top + bottom) / 2} {x + w / 2} {top} Z", WATER, sw=5)
        + path(f"M {x - 3} {top + 10} L {x - 3} {bottom - 10}", "none", stroke=WATER_LT, sw=5)
    )


def tap(x, y):
    """A tap whose spout opens at (x, y)."""
    return (
        rect(x - 150, y - 95, 40, 70, 10, "#B8C3CC")
        + path(f"M {x - 110} {y - 80} L {x - 20} {y - 80} Q {x + 20} {y - 80} {x + 20} {y - 40} L {x + 20} {y} L {x - 20} {y} L {x - 20} {y - 40} L {x - 110} {y - 40} Z", "#C9D3DB")
        + rect(x - 80, y - 115, 40, 35, 8, "#A9B5BF")
    )


def bubbles(points):
    return "".join(
        circle(x, y, r, "#FFFFFF", stroke="#8BCFEA", sw=4) + f'<circle cx="{x - r * 0.35}" cy="{y - r * 0.35}" r="{r * 0.25}" fill="#BFE9F7"/>'
        for x, y, r in points
    )
