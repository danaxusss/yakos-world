"""Memory cards: sun, star, heart, flower, car, boat, cake, bee, moon, tree."""

import math

from pictures_kit import *  # noqa: F401,F403
from pictures_zoo import bee


def kawaii(cx, cy, s=1.0, gap=30):
    return (
        eye(cx - gap * s, cy, 1.0 * s) + eye(cx + gap * s, cy, 1.0 * s)
        + smile(cx, cy + 28 * s, w=16 * s, sw=5)
        + cheeks(cx - gap * 1.7 * s, cx + gap * 1.7 * s, cy + 22 * s, 9 * s)
    )


def sun():
    rays = "".join(
        path(
            f"M {256 + 125 * math.cos(math.radians(a - 9))} {256 + 125 * math.sin(math.radians(a - 9))} "
            f"L {256 + 200 * math.cos(math.radians(a))} {256 + 200 * math.sin(math.radians(a))} "
            f"L {256 + 125 * math.cos(math.radians(a + 9))} {256 + 125 * math.sin(math.radians(a + 9))} Z",
            "#F7A531",
        )
        for a in range(0, 360, 30)
    )
    return svg(rays, circle(256, 256, 130, "#FFD23F"), shine(205, 195, 40, 20), kawaii(256, 250, 1.3))


def star_card():
    return svg(star(256, 270, 200, "#FFD23F", sw=OW), shine(200, 210, 30, 14), kawaii(256, 285, 1.2))


def heart():
    return svg(
        path("M 256 440 Q 60 320 75 185 Q 95 80 200 95 Q 240 105 256 150 Q 272 105 312 95 Q 417 80 437 185 Q 452 320 256 440 Z", "#EF5B6E"),
        shine(160, 170, 40, 20),
        kawaii(256, 240, 1.2),
    )


def flower():
    petals = "".join(
        ellipse(256 + 95 * math.cos(math.radians(a)), 200 + 95 * math.sin(math.radians(a)), 62, 62, "#F58AB0")
        for a in range(0, 360, 60)
    )
    return svg(
        shadow(cy=478, rx=80, ry=12),
        limb([(256, 300), (256, 470)], 18, "#5DAE4B"),
        path("M 256 400 Q 330 330 380 360 Q 340 420 256 400 Z", "#77C25B"),
        path("M 256 430 Q 180 360 135 390 Q 175 450 256 430 Z", "#77C25B"),
        petals,
        circle(256, 200, 68, "#FFD23F"),
        kawaii(256, 192, 0.9),
    )


def car():
    return svg(
        shadow(cy=445, rx=190),
        path("M 70 380 L 70 300 Q 75 270 120 265 L 160 265 L 205 185 Q 215 170 240 170 L 340 170 Q 365 170 380 190 L 425 265 Q 455 270 455 310 L 455 380 Z", "#E8463E"),
        path("M 180 262 L 220 195 L 280 195 L 280 262 Z", "#BFE9F7"),
        path("M 300 262 L 300 195 L 355 195 L 395 262 Z", "#BFE9F7"),
        rect(420, 300, 30, 22, 8, "#FFE08A", sw=6),
        path("M 70 320 L 455 320", "none", stroke="#C23730", sw=7),
        circle(150, 385, 50, "#3B3B45"), circle(150, 385, 22, "#C9CED6"),
        circle(370, 385, 50, "#3B3B45"), circle(370, 385, 22, "#C9CED6"),
        shine(130, 290, 30, 10, rot=0),
    )


def boat():
    return svg(
        path("M 40 420 Q 90 400 140 420 T 240 420 T 340 420 T 440 420 L 480 420 L 480 480 L 40 480 Z", "#6FC7EA", sw=0, stroke=None),
        limb([(256, 90), (256, 340)], 10, "#8A5A35"),
        path("M 270 95 Q 400 200 410 320 L 270 320 Z", "#FFFFFF"),
        path("M 242 130 Q 150 230 140 320 L 242 320 Z", "#FFD23F"),
        path("M 256 90 L 320 105 L 256 120 Z", "#E8463E", sw=6),
        path("M 80 340 L 440 340 Q 410 430 330 430 L 180 430 Q 100 430 80 340 Z", "#E8463E"),
        path("M 95 370 L 425 370", "none", stroke="#FFFFFF", sw=10),
        path("M 60 440 Q 110 420 160 440 T 260 440 T 360 440 T 460 440", "none", stroke="#3E9BC6", sw=7),
    )


def cake():
    return svg(
        shadow(cy=455, rx=170),
        ellipse(256, 440, 190, 26, "#E9EEF2"),
        path("M 100 260 L 100 410 Q 256 445 412 410 L 412 260 Z", "#F6C9A0"),
        path("M 100 330 Q 256 365 412 330", "none", stroke="#F58AB0", sw=18),
        ellipse(256, 260, 156, 42, "#FFF3F6"),
        path("M 100 262 Q 110 300 130 285 Q 150 310 170 290 Q 195 315 215 295 Q 240 318 262 298 Q 288 318 308 296 Q 332 315 352 292 Q 375 310 392 286 Q 410 300 412 262", "#FFF3F6", sw=OW),
        "".join(circle(x, y, 9, c, sw=3) for x, y, c in [(170, 250, "#E8463E"), (230, 270, "#4FB3E8"), (300, 250, "#FFD23F"), (340, 272, "#77C25B"), (205, 245, "#F58AB0")]),
        rect(242, 150, 26, 90, 8, "#7FC8F8"),
        path("M 255 145 Q 230 110 255 85 Q 280 110 255 145 Z", "#FFB627", sw=6),
    )


def moon():
    return svg(
        path("M 330 90 Q 170 110 160 260 Q 165 410 330 430 Q 140 470 80 300 Q 50 130 210 75 Q 280 60 330 90 Z", "#FFE07A"),
        shine(150, 160, 12, 30, rot=30),
        happy_eye(122, 245, 0.9),
        smile(128, 292, w=12, sw=5),
        f'<ellipse cx="108" cy="275" rx="12" ry="8" fill="{CHEEK}" opacity="0.55"/>',
        sparkle(380, 150, 1.4), sparkle(420, 300, 1.0), sparkle(340, 380, 0.8),
    )


def tree():
    return svg(
        shadow(cy=470, rx=120),
        path("M 225 470 L 235 320 L 277 320 L 287 470 Z", "#9A6B45"),
        circle(180, 230, 85, "#5DAE4B"), circle(332, 230, 85, "#5DAE4B"),
        circle(256, 160, 105, "#69B84A"), circle(256, 270, 90, "#5DAE4B"),
        circle(256, 210, 110, "#69B84A", stroke=None),
        circle(180, 230, 72, "#5DAE4B", stroke=None), circle(332, 230, 72, "#5DAE4B", stroke=None),
        circle(256, 280, 70, "#5DAE4B", stroke=None),
        shine(210, 130, 35, 18),
        circle(200, 250, 16, "#E8463E", sw=5), circle(310, 200, 16, "#E8463E", sw=5), circle(280, 290, 16, "#E8463E", sw=5),
    )


PICTURES = {
    "sun": sun, "star": star_card, "heart": heart, "flower": flower, "car": car,
    "boat": boat, "cake": cake, "bee": bee, "moon": moon, "tree": tree,
}
