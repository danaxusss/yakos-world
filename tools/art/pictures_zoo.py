"""Zoo animals: cow, sheep, cat, dog, rooster, duck, lion, frog, bee, owl."""

from pictures_kit import *  # noqa: F401,F403


def face(cx, cy, s=1.0, mouth="smile", eye_gap=38):
    return eye(cx - eye_gap * s, cy, 1.15 * s) + eye(cx + eye_gap * s, cy, 1.15 * s)


def cow():
    W, P, PINK = "#FBF8F2", "#3F3330", "#F4B3A8"
    return svg(
        shadow(),
        ellipse(256, 380, 120, 85, W),
        path("M 200 330 Q 215 300 250 320 Q 245 360 205 365 Z", P, sw=0, stroke=None),
        limb([(200, 420), (200, 455)], 38, W), limb([(312, 420), (312, 455)], 38, W),
        ellipse(200, 458, 24, 12, P), ellipse(312, 458, 24, 12, P),
        path("M 150 165 Q 125 120 145 105 Q 158 130 172 150 Z", "#F2D9A6"),
        path("M 362 165 Q 387 120 367 105 Q 354 130 340 150 Z", "#F2D9A6"),
        ellipse(120, 200, 42, 22, W, extra='transform="rotate(-20 120 200)"'),
        ellipse(392, 200, 42, 22, W, extra='transform="rotate(20 392 200)"'),
        ellipse(122, 200, 22, 10, PINK, stroke=None, extra='transform="rotate(-20 122 200)"'),
        ellipse(390, 200, 22, 10, PINK, stroke=None, extra='transform="rotate(20 390 200)"'),
        ellipse(256, 215, 118, 108, W),
        path("M 300 120 Q 350 125 355 175 Q 320 185 295 160 Z", P, stroke=None),
        face(256, 200),
        ellipse(256, 278, 82, 50, PINK),
        ellipse(228, 275, 9, 13, "#B86E66", stroke=None), ellipse(284, 275, 9, 13, "#B86E66", stroke=None),
        smile(256, 300, w=18, sw=5),
        cheeks(178, 334, 240, 10),
    )


def sheep():
    WOOL, FACE = "#FFFDF7", "#5A463F"
    import math
    wool = "".join(circle(256 + 125 * math.cos(math.radians(a)), 360 + 80 * math.sin(math.radians(a)), 40, WOOL) for a in range(0, 360, 30))
    tuft = "".join(circle(256 + 70 * math.cos(math.radians(a)), 150 + 28 * math.sin(math.radians(a)), 30, WOOL) for a in range(180, 361, 45))
    return svg(
        shadow(),
        limb([(205, 420), (205, 455)], 30, FACE), limb([(307, 420), (307, 455)], 30, FACE),
        wool, ellipse(256, 360, 125, 80, WOOL, stroke=None),
        ellipse(150, 215, 45, 22, FACE, extra='transform="rotate(25 150 215)"'),
        ellipse(362, 215, 45, 22, FACE, extra='transform="rotate(-25 362 215)"'),
        ellipse(256, 230, 92, 100, FACE),
        tuft,
        eye(222, 225, 1.1), eye(290, 225, 1.1),
        ellipse(256, 275, 14, 9, "#2A1E1A", stroke=None),
        smile(256, 292, w=16, sw=5),
        cheeks(205, 307, 265, 10, opacity=0.6),
    )


def cat():
    F, D = "#F3A64B", "#D9822B"
    return svg(
        shadow(),
        curve_limb("M 350 420 Q 430 400 420 320 Q 415 290 440 280", 26, F),
        ellipse(256, 380, 105, 85, F),
        ellipse(256, 395, 55, 55, "#FCE6C8", stroke=None),
        ellipse(215, 458, 30, 16, F), ellipse(297, 458, 30, 16, F),
        path("M 160 170 L 150 70 L 225 125 Z", F), path("M 352 170 L 362 70 L 287 125 Z", F),
        path("M 168 150 L 162 95 L 205 128 Z", "#F7B9A8", stroke=None), path("M 344 150 L 350 95 L 307 128 Z", "#F7B9A8", stroke=None),
        ellipse(256, 215, 120, 105, F),
        path("M 256 112 L 244 150 M 226 116 L 222 145 M 286 116 L 290 145", "none", stroke=D, sw=8),
        face(256, 210, eye_gap=45),
        path("M 246 250 L 266 250 L 256 262 Z", "#E57373", sw=4),
        path("M 256 262 Q 240 282 228 270 M 256 262 Q 272 282 284 270", "none", sw=5),
        path("M 160 250 L 110 240 M 162 265 L 112 272 M 352 250 L 402 240 M 350 265 L 400 272", "none", sw=4),
        cheeks(185, 327, 252, 11),
    )


def dog():
    F, E = "#C98B52", "#7A4A2B"
    return svg(
        shadow(),
        curve_limb("M 350 400 Q 420 380 425 320", 24, F),
        ellipse(256, 380, 105, 85, F),
        ellipse(256, 395, 55, 55, "#F3DEC3", stroke=None),
        ellipse(215, 458, 30, 16, F), ellipse(297, 458, 30, 16, F),
        ellipse(256, 215, 115, 105, F),
        path("M 160 140 Q 110 150 115 260 Q 140 280 165 240 Z", E),
        path("M 352 140 Q 402 150 397 260 Q 372 280 347 240 Z", E),
        ellipse(225, 195, 30, 34, "#F3DEC3", stroke=None),
        face(256, 200, eye_gap=40),
        ellipse(256, 268, 58, 40, "#F3DEC3"),
        ellipse(256, 252, 20, 14, "#2A1E1A", stroke=None),
        path("M 256 266 Q 240 290 225 278 M 256 266 Q 272 290 287 278", "none", sw=5),
        path("M 244 284 Q 256 318 268 284 Z", "#E57373", sw=4),
        cheeks(180, 332, 248, 11),
    )


def rooster():
    B, R, Y = "#FBF6EC", "#E0463C", "#F5B731"
    return svg(
        shadow(),
        limb([(230, 410), (225, 455)], 12, Y), limb([(285, 410), (290, 455)], 12, Y),
        path("M 205 458 L 245 458 M 270 458 L 310 458", "none", stroke=OUT, sw=12),
        path("M 330 300 Q 420 180 445 240 Q 470 300 400 340 Q 450 330 440 380 Q 400 420 340 380 Z", "#2F8F6B"),
        path("M 345 310 Q 410 230 425 265", "none", stroke="#1F6B4F", sw=7),
        ellipse(256, 340, 100, 85, B),
        path("M 210 330 Q 250 380 300 340", "none", stroke="#E2D7C1", sw=7),
        circle(256, 205, 80, B),
        path("M 205 140 Q 200 90 235 110 Q 245 70 270 105 Q 300 80 300 135 Z", R),
        path("M 336 205 L 385 218 L 336 232 Z", Y),
        path("M 330 238 Q 345 275 322 285 Q 305 270 318 240 Z", R),
        eye(290, 195, 1.1),
        cheeks(255, 1000, 235, 11),
    )


def duck():
    Y, O = "#FFD23F", "#F39A2B"
    return svg(
        shadow(),
        ellipse(220, 458, 34, 14, O), ellipse(300, 458, 34, 14, O),
        path("M 130 360 Q 110 300 160 300 L 330 300 Q 420 290 400 380 Q 380 450 260 450 Q 150 450 130 360 Z", Y),
        path("M 270 335 Q 330 310 365 345 Q 330 395 270 360 Q 255 345 270 335 Z", "#F5BE2A"),
        path("M 130 330 Q 100 300 105 280 Q 130 300 150 310 Z", Y),
        circle(256, 200, 95, Y),
        shine(215, 150, 30, 15),
        path("M 240 105 Q 245 80 265 90 Q 260 100 258 108", "none", sw=6),
        path("M 200 250 Q 256 215 312 250 Q 256 300 200 250 Z", O),
        path("M 206 252 Q 256 262 306 252", "none", sw=5),
        eye(215, 200, 1.1), eye(297, 200, 1.1),
        cheeks(175, 337, 232, 11),
    )


def lion():
    import math
    M, F = "#C9692E", "#F2B24C"
    mane = "".join(
        circle(256 + 130 * math.cos(math.radians(a)), 215 + 122 * math.sin(math.radians(a)), 42, M)
        for a in range(0, 360, 30)
    )
    return svg(
        shadow(),
        curve_limb("M 345 410 Q 420 410 430 350", 18, F), circle(432, 340, 18, M),
        ellipse(256, 385, 100, 80, F),
        ellipse(215, 458, 30, 16, F), ellipse(297, 458, 30, 16, F),
        mane, circle(256, 215, 130, M, stroke=None),
        circle(170, 120, 28, F), circle(342, 120, 28, F),
        circle(256, 215, 102, F),
        eye(220, 200, 1.1), eye(292, 200, 1.1),
        ellipse(256, 262, 50, 34, "#FBE3B5", stroke=None),
        path("M 240 245 L 272 245 L 256 262 Z", "#5A3A2A", sw=4),
        path("M 256 262 Q 238 284 222 272 M 256 262 Q 274 284 290 272", "none", sw=5),
        cheeks(185, 327, 250, 11),
    )


def frog():
    G, L = "#69B84A", "#B8E08F"
    return svg(
        shadow(),
        ellipse(160, 440, 55, 22, G), ellipse(352, 440, 55, 22, G),
        ellipse(256, 340, 150, 110, G),
        ellipse(256, 370, 90, 70, L, stroke=None),
        circle(180, 180, 58, G), circle(332, 180, 58, G),
        circle(180, 178, 38, WHITE), circle(332, 178, 38, WHITE),
        eye(182, 182, 1.5), eye(334, 182, 1.5),
        path("M 170 290 Q 256 345 342 290", "none", sw=7),
        cheeks(150, 362, 285, 14),
        limb([(200, 410), (190, 440)], 22, G), limb([(312, 410), (322, 440)], 22, G),
    )


def bee():
    Y, K = "#FFD23F", "#3B2A20"
    return svg(
        shadow(cy=465, rx=110),
        ellipse(185, 175, 62, 82, "#E3F4FB", extra='opacity="0.95" transform="rotate(-25 185 175)"'),
        ellipse(327, 175, 62, 82, "#E3F4FB", extra='opacity="0.95" transform="rotate(25 327 175)"'),
        path("M 380 330 L 430 345 L 380 360 Z", K),
        ellipse(270, 330, 120, 95, Y),
        f'<clipPath id="bb"><ellipse cx="270" cy="330" rx="116" ry="91"/></clipPath>',
        f'<g clip-path="url(#bb)"><rect x="255" y="220" width="34" height="220" fill="{K}"/><rect x="320" y="220" width="34" height="220" fill="{K}"/></g>',
        circle(175, 285, 85, Y),
        path("M 150 210 Q 130 150 110 140", "none", sw=7), circle(108, 138, 12, K),
        path("M 200 205 Q 210 145 230 130", "none", sw=7), circle(232, 128, 12, K),
        eye(145, 280, 1.1), eye(205, 280, 1.1),
        smile(175, 320, w=20, sw=5),
        cheeks(120, 232, 312, 10),
    )


def owl():
    B, L, O = "#9A6B45", "#E9D2AE", "#F39A2B"
    return svg(
        shadow(),
        path("M 140 150 L 130 70 L 200 120 Z", B), path("M 372 150 L 382 70 L 312 120 Z", B),
        ellipse(256, 290, 150, 170, B),
        ellipse(256, 340, 90, 100, L, stroke=None),
        path("M 225 320 q 10 10 20 0 M 265 320 q 10 10 20 0 M 245 355 q 10 10 20 0 M 225 390 q 10 10 20 0 M 265 390 q 10 10 20 0", "none", stroke="#B99A72", sw=5),
        path("M 110 260 Q 80 340 140 400", "none", stroke="#7A5233", sw=10),
        path("M 402 260 Q 432 340 372 400", "none", stroke="#7A5233", sw=10),
        circle(195, 200, 55, "#FBF3E4"), circle(317, 200, 55, "#FBF3E4"),
        eye(195, 202, 1.7), eye(317, 202, 1.7),
        path("M 240 240 L 272 240 L 256 272 Z", O, sw=5),
        ellipse(215, 458, 28, 12, O), ellipse(297, 458, 28, 12, O),
    )


PICTURES = {
    "cow": cow, "sheep": sheep, "cat": cat, "dog": dog, "rooster": rooster,
    "duck": duck, "lion": lion, "frog": frog, "bee": bee, "owl": owl,
}
