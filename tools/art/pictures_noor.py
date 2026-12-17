"""Noor Garden pictures: wudu steps, salah positions, du'a moments and kind
choices. Yako is a child in these; there are no prophets, angels or
other people's faces. Salah shows Yako in his white djellaba and cap; in
qiyam his arms rest at his sides (sadl), as is usual in Maliki practice in
Morocco. A teacher reviews these with the rest of Noor Garden.
"""

from pictures_kit import *  # noqa: F401,F403


def bust(cap=False, mood="happy", shirt=TEAL, closed=False):
    """Yako from the chest up, centred."""
    return (
        torso_tee(256, 330, w=230, h=190, color=shirt, with_star=(shirt == TEAL))
        + head_front(256, 220, r=105, mood=mood, cap=cap, eyes_closed=closed)
    )


# --- Wudu ---------------------------------------------------------------

def bismillah():
    return svg(
        f'<circle cx="256" cy="230" r="200" fill="#FFF4C8" opacity="0.8"/>',
        bust(mood="calm"),
        mitten(170, 400, angle=-15, s=1.0, thumb=1),
        mitten(342, 400, angle=15, s=1.0, thumb=-1),
        sparkle(90, 110, 1.3), sparkle(420, 90, 1.0), sparkle(440, 230, 0.8),
    )


def hands():
    return svg(
        tap(300, 130),
        water_stream(300, 130, 290),
        mitten(250, 330, angle=-60, s=1.4, thumb=1),
        mitten(350, 330, angle=60, s=1.4, thumb=-1),
        drops([(190, 420), (400, 430), (300, 450)]),
        bubbles([(160, 300, 16), (430, 290, 12)]),
    )


def mouth():
    return svg(
        bust(),
        mitten(256, 365, angle=180, s=1.05, thumb=1),
        ellipse(256, 345, 40, 12, WATER, sw=4),
        drops([(150, 360), (370, 380)]),
    )


def nose():
    return svg(
        torso_tee(230, 330, w=230, h=190),
        head_side(230, 220, r=105, facing=1),
        mitten(370, 270, angle=-80, s=0.95, thumb=-1),
        drops([(410, 200), (440, 250), (420, 320)]),
    )


def face():
    return svg(
        bust(closed=True),
        mitten(120, 270, angle=20, s=0.95, thumb=-1),
        mitten(392, 270, angle=-20, s=0.95, thumb=1),
        drops([(200, 150), (320, 140), (256, 105), (150, 200), (370, 190)]),
    )


def arms():
    return svg(
        tap(330, 120),
        water_stream(330, 120, 240),
        limb([(60, 300), (420, 300)], 70, SKIN),
        limb([(40, 300), (130, 300)], 86, TEAL),
        mitten(445, 300, angle=90, s=1.0, thumb=-1),
        drops([(250, 370), (330, 390), (410, 365)]),
        f'<path d="M 140 340 Q 260 360 400 340" fill="none" stroke="{WATER_LT}" stroke-width="8" stroke-linecap="round"/>',
    )


def head():
    return svg(
        bust(),
        limb([(330, 330), (380, 200), (300, 110)], 34, SKIN),
        mitten(256, 105, angle=200, s=1.05, thumb=-1),
        drops([(150, 110), (370, 90)]),
    )


def ears():
    return svg(
        bust(),
        limb([(120, 470), (80, 330), (125, 245)], 34, SKIN),
        limb([(392, 470), (432, 330), (387, 245)], 34, SKIN),
        circle(140, 238, 24, SKIN), circle(372, 238, 24, SKIN),
        drops([(70, 180), (442, 180)]),
    )


def feet():
    foot = (
        path("M 120 300 L 140 400 Q 145 440 200 440 L 380 440 Q 420 438 418 410 Q 410 380 330 370 L 250 350 L 240 300 Z", SKIN)
        + "".join(circle(x, 432 - (i * 6), 14 - i, SKIN, sw=5) for i, x in enumerate([400, 372, 350, 330, 312]))
        + limb([(150, 140), (190, 300)], 100, NAVY)
    )
    return svg(
        shadow(cy=455, rx=180),
        path("M 300 60 Q 420 60 430 150 L 380 160 Q 370 110 320 110 Z", "#C9D3DB"),
        water_stream(420, 160, 330, w=24),
        foot,
        drops([(460, 380), (330, 330)]),
    )


# --- Salah --------------------------------------------------------------

def robe_front(top=220, bottom=440):
    return path(
        f"M 190 {top} Q 256 {top - 20} 322 {top} L 350 {bottom} Q 256 {bottom + 18} 162 {bottom} Z",
        ROBE,
    ) + path(f"M 256 {top + 10} L 256 {top + 90}", "none", stroke=ROBE_SH, sw=6)


def feet_front():
    return ellipse(222, 455, 30, 14, SKIN) + ellipse(290, 455, 30, 14, SKIN)


def mat():
    return path("M 70 470 L 442 470 L 470 495 L 42 495 Z", "#2E8B7A", sw=6) + path("M 60 482 L 452 482", "none", stroke=STAR, sw=4)


def takbir():
    return svg(
        mat(), feet_front(), robe_front(),
        limb([(200, 240), (125, 285), (130, 200)], 40, ROBE),
        limb([(312, 240), (387, 285), (382, 200)], 40, ROBE),
        head_front(256, 140, r=78, mood="calm", cap=True),
        mitten(130, 165, angle=-5, s=0.75, thumb=1),
        mitten(382, 165, angle=5, s=0.75, thumb=-1),
    )


def qiyam():
    return svg(
        mat(), feet_front(),
        limb([(200, 240), (180, 320), (182, 370)], 40, ROBE),
        limb([(312, 240), (332, 320), (330, 370)], 40, ROBE),
        robe_front(),
        circle(180, 385, 22, SKIN), circle(332, 385, 22, SKIN),
        head_front(256, 140, r=78, mood="calm", cap=True),
    )


def ruku():
    return svg(
        mat(),
        limb([(180, 440), (180, 250)], 72, ROBE),
        ellipse(205, 458, 36, 14, SKIN),
        limb([(170, 250), (330, 245)], 96, ROBE),
        head_side(388, 262, r=62, facing=1, cap=True, closed=True),
        limb([(320, 255), (210, 345)], 34, ROBE),
        circle(203, 350, 22, SKIN),
    )


def sujud():
    return svg(
        mat(),
        limb([(205, 445), (95, 452)], 52, ROBE),
        ellipse(80, 452, 22, 14, SKIN),
        limb([(185, 345), (210, 440)], 72, ROBE),
        limb([(185, 345), (320, 405)], 92, ROBE),
        head_side(372, 418, r=52, facing=1, cap=True, closed=True),
        limb([(320, 400), (330, 445), (345, 458)], 30, ROBE),
        ellipse(360, 462, 26, 10, SKIN),
    )


def jalsa():
    return svg(
        mat(),
        limb([(140, 452), (285, 452)], 48, ROBE),
        limb([(160, 412), (300, 412)], 70, ROBE),
        limb([(170, 400), (175, 265)], 104, ROBE),
        limb([(195, 275), (230, 345), (285, 395)], 32, ROBE),
        circle(292, 400, 21, SKIN),
        head_side(185, 190, r=66, facing=1, cap=True, closed=True),
    )


def taslim():
    return svg(
        mat(),
        ellipse(256, 430, 170, 48, ROBE),
        path("M 192 235 Q 256 215 320 235 L 345 420 L 167 420 Z", ROBE),
        limb([(198, 255), (175, 340), (175, 405)], 38, ROBE),
        limb([(314, 255), (337, 340), (337, 405)], 38, ROBE),
        circle(175, 418, 21, SKIN), circle(337, 418, 21, SKIN),
        head_side(256, 160, r=74, facing=1, cap=True),
        sparkle(410, 150, 1.0),
    )


# --- Du'a moments ---------------------------------------------------------

def eating():
    return svg(
        shadow(cy=440, rx=200),
        ellipse(256, 400, 200, 50, "#E9EEF2"),
        path("M 90 330 Q 100 440 256 445 Q 412 440 422 330 Z", "#E3874A"),
        path("M 100 360 Q 256 390 412 360", "none", stroke="#FFD23F", sw=10),
        ellipse(256, 330, 166, 36, "#F7D98A"),
        "".join(circle(x, y, 13, c, sw=4) for x, y, c in [(200, 320, "#F39A2B"), (250, 312, "#77C25B"), (300, 322, "#F39A2B"), (230, 336, "#E8463E"), (280, 340, "#77C25B")]),
        path("M 200 270 Q 185 240 200 215 Q 215 190 200 165 M 256 260 Q 241 230 256 205 Q 271 180 256 155 M 312 270 Q 297 240 312 215 Q 327 190 312 165",
             "none", stroke="#C9D3DB", sw=8),
        ellipse(430, 255, 55, 45, "#E8B064"), path("M 400 245 Q 430 230 460 245", "none", stroke="#C88A3E", sw=6),
    )


def sleeping():
    return svg(
        rect(40, 300, 432, 130, 30, "#8A5A35"),
        rect(40, 260, 60, 200, 20, "#7A4A2B"),
        ellipse(160, 290, 80, 42, "#FFFFFF"),
        head_front(165, 250, r=52, mood="calm"),
        path("M 120 330 Q 160 260 300 280 L 470 290 L 470 380 L 110 380 Z", "#7FB8E6"),
        "".join(star(x, y, 14, "#FFFFFF", stroke=None) for x, y in [(220, 330), (300, 350), (380, 320), (430, 360)]),
        path("M 390 70 Q 300 90 305 160 Q 315 220 390 230 Q 290 270 260 170 Q 250 90 330 60 Q 360 55 390 70 Z", "#FFE07A"),
        sparkle(150, 90, 1.2), sparkle(460, 130, 0.9), sparkle(220, 190, 0.7),
        path("M 250 165 L 280 165 L 250 195 L 280 195", "none", stroke="#7FB8E6", sw=7),
    )


def waking():
    import math

    rays = "".join(
        path(f"M {256 + 110 * math.cos(math.radians(a))} {300 + 110 * math.sin(math.radians(a))} "
             f"L {256 + 170 * math.cos(math.radians(a))} {300 + 170 * math.sin(math.radians(a))}", "none", stroke="#F7A531", sw=14)
        for a in range(190, 360, 25)
    )
    return svg(
        rect(40, 40, 432, 432, 40, "#BFE9F7", stroke=None),
        rays,
        circle(256, 300, 95, "#FFD23F"),
        happy_eye(226, 290, 1.0), happy_eye(286, 290, 1.0), smile(256, 320, w=16, sw=5),
        path("M 40 360 Q 160 290 280 370 Q 380 320 472 360 L 472 472 L 40 472 Z", "#77C25B"),
        rect(40, 40, 432, 432, 40, "none", sw=24),
        rect(40, 40, 432, 432, 40, "none", stroke="#E9C08A", sw=14),
    )


def leaving_home():
    return svg(
        path("M 60 470 L 60 200 L 256 70 L 452 200 L 452 470 Z", "#F4E3C3"),
        path("M 40 210 L 256 60 L 472 210", "none", sw=22, stroke="#C8643B"),
        path("M 180 470 L 180 280 Q 256 200 332 280 L 332 470 Z", "#5A3A2A"),
        path("M 192 470 L 192 285 Q 256 215 320 285 L 320 470 Z", "#BFE9F7", sw=0, stroke=None),
        path("M 192 470 L 192 285 Q 210 262 230 252 L 240 470 Z", "#2E8B7A"),
        circle(228, 380, 7, STAR, sw=3),
        path("M 192 470 L 320 470 L 400 508 L 112 508 Z", "#F7D98A", sw=6),
        sparkle(280, 330, 1.0, "#FFFFFF"), sparkle(430, 110, 1.0),
        rect(370, 230, 60, 60, 10, "#BFE9F7"),
        rect(82, 230, 60, 60, 10, "#BFE9F7"),
    )


# --- Kind choices ---------------------------------------------------------

def block(x, y, s, color):
    return rect(x - s / 2, y - s / 2, s, s, 10, color)


def toy_box(cx=256, top=300):
    return path(f"M {cx - 150} {top} L {cx + 150} {top} L {cx + 135} {top + 150} L {cx - 135} {top + 150} Z", "#FFC93C") + path(
        f"M {cx - 150} {top + 40} L {cx + 150} {top + 40}", "none", stroke="#E9A92A", sw=8
    )


def share():
    return svg(
        shadow(cy=465, rx=170),
        block(210, 290, 70, "#E8463E"), block(300, 285, 64, "#4FB3E8"),
        toy_box(),
        sleeve_arm([(20, 200), (120, 220), (200, 210)], width=36),
        mitten(225, 205, angle=80, s=0.85, thumb=-1),
        sleeve_arm([(500, 220), (400, 230), (320, 215)], color="#F2EBD3", width=36),
        mitten(292, 210, angle=-80, s=0.85, thumb=1),
        block(258, 205, 60, "#77C25B"),
        circle(256, 120, 0, "none"),
        sparkle(256, 110, 1.2),
    )


def keep():
    return svg(
        shadow(cy=465, rx=170),
        block(190, 280, 70, "#E8463E"), block(270, 270, 72, "#4FB3E8"), block(330, 290, 60, "#77C25B"),
        block(230, 215, 62, "#F58AB0"), block(300, 210, 60, "#FFD23F"),
        toy_box(),
        sleeve_arm([(40, 230), (90, 340), (180, 390)], width=40),
        sleeve_arm([(472, 230), (422, 340), (332, 390)], width=40),
        circle(190, 395, 26, SKIN), circle(322, 395, 26, SKIN),
    )


def help_():
    return svg(
        f'<circle cx="256" cy="256" r="190" fill="#FFF4C8"/>',
        sleeve_arm([(40, 90), (150, 180), (230, 240)], width=44),
        sleeve_arm([(470, 430), (360, 340), (285, 280)], color="#F58AB0", skin="#E3B08A", width=44),
        circle(256, 258, 52, SKIN),
        path("M 225 230 Q 256 215 288 236 M 222 258 Q 256 245 292 262 M 226 284 Q 256 275 286 290", "none", sw=6),
        sparkle(400, 120, 1.2), sparkle(110, 380, 1.0),
    )


def walk_away():
    return svg(
        shadow(cy=420, rx=170),
        path("M 60 330 L 140 330 M 40 370 L 130 370 M 70 290 L 130 290", "none", stroke="#9AA5AF", sw=10),
        sneaker(310, 370, s=1.6, facing=1),
        "".join(ellipse(x, 455, 16, 8, "#9AA5AF", stroke=None) for x in (90, 160, 230)),
    )


def carry():
    return svg(
        shadow(cy=465, rx=140),
        limb([(200, 130), (190, 70), (322, 70), (312, 130)], 12, "#8A5A35"),
        path("M 140 150 L 372 150 L 392 450 L 120 450 Z", "#E3B97E"),
        path("M 160 150 Q 170 100 200 150 M 330 150 Q 360 90 370 150", "#77C25B", sw=6),
        path("M 210 150 L 250 70 L 270 80 L 240 150 Z", "#F39A2B", sw=6),
        ellipse(300, 135, 50, 26, "#E8B064"),
        mitten(256, 90, angle=180, s=1.0, thumb=1),
        star(256, 300, 40, STAR),
    )


def play():
    return svg(
        shadow(cy=465, rx=120),
        path("M 70 200 L 140 200 M 50 250 L 120 250 M 70 300 L 140 300", "none", stroke="#9AA5AF", sw=10),
        circle(300, 260, 140, "#FFFFFF"),
        path("M 300 200 L 345 233 L 328 285 L 272 285 L 255 233 Z", OUT, sw=4),
        path("M 300 200 L 300 125 M 345 233 L 420 210 M 328 285 L 375 350 M 272 285 L 225 350 M 255 233 L 180 210",
             "none", sw=6),
        shine(240, 180, 30, 14),
    )


def give():
    return svg(
        f'<circle cx="256" cy="240" r="190" fill="#FFF4C8"/>',
        sleeve_arm([(30, 420), (150, 360), (230, 330)], width=46),
        ellipse(300, 290, 105, 70, "#E8B064"),
        path("M 225 280 Q 300 255 375 280", "none", stroke="#C88A3E", sw=7),
        path("M 240 305 Q 300 290 360 305", "none", stroke="#C88A3E", sw=6),
        mitten(255, 345, angle=110, s=1.0, thumb=-1),
        sparkle(410, 130, 1.1), sparkle(140, 150, 0.8),
    )


def walk_past():
    return svg(
        shadow(cy=420, rx=200),
        sneaker(170, 370, s=1.3, facing=1),
        sneaker(360, 330, s=1.3, facing=1),
        path("M 30 300 L 80 300 M 20 340 L 70 340", "none", stroke="#9AA5AF", sw=10),
    )


def thanks():
    return svg(
        shadow(cy=465, rx=150),
        rect(116, 250, 280, 200, 18, "#EF5B6E"),
        rect(100, 200, 312, 70, 16, "#F27C8C"),
        rect(232, 200, 48, 250, 0, STAR),
        path("M 256 200 Q 180 120 170 170 Q 175 205 256 200 Q 335 205 342 170 Q 332 120 256 200 Z", STAR),
        path("M 256 70 Q 210 30 190 70 Q 180 100 256 140 Q 332 100 322 70 Q 302 30 256 70 Z", "#EF5B6E"),
        sparkle(110, 110, 1.1), sparkle(410, 120, 1.1),
    )


def grab():
    return svg(
        path("M 30 230 L 110 230 M 50 280 L 130 280 M 30 330 L 110 330", "none", stroke="#9AA5AF", sw=10),
        rect(220, 220, 200, 150, 14, "#EF5B6E"),
        rect(305, 220, 32, 150, 0, STAR),
        sleeve_arm([(500, 120), (420, 150), (400, 200)], width=40),
        mitten(392, 220, angle=-150, s=0.95, thumb=1, fingers=False),
    )


def wash():
    return svg(
        tap(300, 120),
        water_stream(300, 120, 270),
        mitten(250, 320, angle=-60, s=1.4, thumb=1),
        mitten(350, 320, angle=60, s=1.4, thumb=-1),
        bubbles([(200, 260, 22), (400, 250, 18), (300, 390, 26), (170, 360, 14), (430, 360, 16)]),
        rect(80, 420, 110, 50, 20, "#F58AB0"),
        sparkle(450, 120, 1.0),
    )


def germ(x, y, r):
    return (
        "".join(limb([(x, y), (x + r * 1.3 * c, y + r * 1.3 * s)], 6, "#8CC152") for c, s in [(1, 0), (-1, 0), (0, 1), (0, -1), (0.7, 0.7), (-0.7, -0.7), (0.7, -0.7), (-0.7, 0.7)])
        + circle(x, y, r, "#8CC152")
        + eye(x - r * 0.35, y - r * 0.1, r / 30) + eye(x + r * 0.35, y - r * 0.1, r / 30)
    )


def eat_dirty():
    return svg(
        mitten(256, 300, angle=0, s=2.0, thumb=1),
        "".join(ellipse(x, y, rx, ry, "#8A5A35", stroke=None, extra='opacity="0.85"') for x, y, rx, ry in [(230, 260, 22, 14), (280, 320, 26, 16), (240, 340, 14, 10), (300, 240, 12, 9), (212, 300, 10, 8)]),
        germ(110, 150, 30), germ(400, 120, 26), germ(420, 380, 22),
    )


GROUPS = {
    "noor/wudu": {
        "bismillah": bismillah, "hands": hands, "mouth": mouth, "nose": nose,
        "face": face, "arms": arms, "head": head, "ears": ears, "feet": feet,
    },
    "noor/salah": {
        "takbir": takbir, "qiyam": qiyam, "ruku": ruku, "sujud": sujud,
        "jalsa": jalsa, "taslim": taslim,
    },
    "noor/dua": {
        "eating": eating, "sleeping": sleeping, "waking": waking, "leaving_home": leaving_home,
    },
    "noor/kind": {
        "share": share, "keep": keep, "help": help_, "walk_away": walk_away,
        "carry": carry, "play": play, "give": give, "walk_past": walk_past,
        "thanks": thanks, "grab": grab, "wash": wash, "eat_dirty": eat_dirty,
    },
}
