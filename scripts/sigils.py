#!/usr/bin/env python3
"""Builds fonts/YggdrasilSigils.otf, the franchise sigils as real glyphs one cell wide.

The sigils live in the Supplementary Private Use Area B from U+10E000, which no Nerd Font uses, and
yggdrasil/sigils swaps them in for a skin's Nerd Font glyphs once Ghostty can draw them.
Needs fontTools: python3 -m pip install fonttools
"""

import math
import os
import sys

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.t2CharStringPen import T2CharStringPen

FIRST = 0x10E000
EM = 1000
# one cell, the advance of JetBrains Mono and Monaspace on a 1000 unit em
ADVANCE = 600
ASCENT = 800
DESCENT = -200
# the middle of a cell where an icon sits, between the baseline and the cap height
CX, CY = 300, 330

OUT = os.path.join(os.path.dirname(__file__), "..", "fonts", "YggdrasilSigils.otf")


def circle(cx, cy, r, clockwise=False, steps=64):
    """A circle as a polygon, counterclockwise for a shape and clockwise for a hole."""
    points = [
        (cx + r * math.cos(2 * math.pi * i / steps), cy + r * math.sin(2 * math.pi * i / steps))
        for i in range(steps)
    ]
    return points[::-1] if clockwise else points


def ring(cx, cy, outer, inner):
    """A full ring: the outer circle and the hole inside it."""
    return [circle(cx, cy, outer), circle(cx, cy, inner, clockwise=True)]


def arc(cx, cy, outer, inner, start, end, steps=24):
    """A thick arc between two angles in degrees, as one closed shape."""
    a0, a1 = math.radians(start), math.radians(end)
    out = [
        (cx + outer * math.cos(a0 + (a1 - a0) * i / steps), cy + outer * math.sin(a0 + (a1 - a0) * i / steps))
        for i in range(steps + 1)
    ]
    back = [
        (cx + inner * math.cos(a1 - (a1 - a0) * i / steps), cy + inner * math.sin(a1 - (a1 - a0) * i / steps))
        for i in range(steps + 1)
    ]
    return out + back


def star(cx, cy, outer, inner, points=4, turn=90):
    """A star with sharp points, the first one at turn degrees."""
    shape = []
    for i in range(points * 2):
        r = outer if i % 2 == 0 else inner
        a = math.radians(turn + 180 * i / points)
        shape.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return shape


def rect(x0, y0, x1, y1):
    return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]


def bar(x0, y0, x1, y1, width):
    """A straight stroke from one point to another."""
    dx, dy = x1 - x0, y1 - y0
    length = math.hypot(dx, dy)
    nx, ny = -dy / length * width / 2, dx / length * width / 2
    return [(x0 + nx, y0 + ny), (x0 - nx, y0 - ny), (x1 - nx, y1 - ny), (x1 + nx, y1 + ny)]


def leaf(cx, cy, length, width, angle, steps=24):
    """A pointed leaf from its base, grown toward angle in degrees."""
    a = math.radians(angle)
    shape = []
    for i in range(steps * 2):
        t = i / steps if i < steps else 2 - i / steps
        side = 1 if i < steps else -1
        along = t * length
        across = side * math.sin(math.pi * t) * width / 2
        shape.append((cx + along * math.cos(a) - across * math.sin(a), cy + along * math.sin(a) + across * math.cos(a)))
    return shape


def ellipse(cx, cy, rx, ry, clockwise=False, steps=64):
    """An ellipse as a polygon, counterclockwise for a shape and clockwise for a hole."""
    points = [
        (cx + rx * math.cos(2 * math.pi * i / steps), cy + ry * math.sin(2 * math.pi * i / steps))
        for i in range(steps)
    ]
    return points[::-1] if clockwise else points


def heart(cx, cy, size, steps=72):
    """The classic heart curve, scaled to size."""
    shape = []
    for i in range(steps):
        t = 2 * math.pi * i / steps
        x = 16 * math.sin(t) ** 3
        y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        shape.append((cx + x * size / 32, cy + y * size / 32))
    return shape


def drop(cx, cy, size, steps=48):
    """A drop of blood, round at the bottom and pointed at the top."""
    shape = []
    for i in range(steps):
        t = 2 * math.pi * i / steps
        x = math.sin(t) * (1 - math.cos(t)) / 2 * 1.3
        y = math.cos(t)
        shape.append((cx + x * size / 2, cy + y * size / 2))
    return shape


def area(points):
    """Twice the signed area, positive for a counterclockwise contour."""
    return sum(x0 * y1 - x1 * y0 for (x0, y0), (x1, y1) in zip(points, points[1:] + points[:1]))


def filled(points):
    """The contour turned clockwise, the way every filled shape of the newer sigils runs."""
    return points if area(points) < 0 else points[::-1]


def hole(points):
    """The contour turned counterclockwise, cut out of the clockwise shape around it."""
    return points if area(points) > 0 else points[::-1]


def tilted_ellipse(cx, cy, rx, ry, angle, steps=48):
    """An ellipse turned by angle in degrees."""
    a = math.radians(angle)
    points = []
    for i in range(steps):
        t = 2 * math.pi * i / steps
        x, y = rx * math.cos(t), ry * math.sin(t)
        points.append((cx + x * math.cos(a) - y * math.sin(a), cy + x * math.sin(a) + y * math.cos(a)))
    return points


def crescent(cx, cy, r, lean, steps=40):
    """A crescent moon lit on its left, lean from -1 (thin) to 1 (almost full)."""
    limb = [(cx - r * math.cos(math.asin(y)), cy + r * y) for y in [1 - 2 * i / steps for i in range(steps + 1)]]
    terminator = [(cx + lean * r * math.cos(math.asin(y)), cy + r * y) for y in [-1 + 2 * i / steps for i in range(1, steps)]]
    return limb + terminator


def flame(cx, cy, size, steps=64):
    """A flame, a drop that licks from side to side as it rises."""
    points = []
    for i in range(steps):
        t = 2 * math.pi * i / steps
        wobble = 1 + 0.18 * math.sin(3 * t)
        x = math.sin(t) * (1 - math.cos(t)) / 2 * 1.2 * wobble
        y = math.cos(t)
        points.append((cx + x * size / 2, cy + y * size / 2))
    return points


def sector(cx, cy, inner, rx, ry, start, end, steps=12):
    """A slice of a stretched ring between two angles, like one blade of a folding fan."""
    a0, a1 = math.radians(start), math.radians(end)
    out = [(cx + rx * math.cos(a0 + (a1 - a0) * i / steps), cy + ry * math.sin(a0 + (a1 - a0) * i / steps)) for i in range(steps + 1)]
    back = [(cx + inner * math.cos(a1 - (a1 - a0) * i / steps), cy + inner * math.sin(a1 - (a1 - a0) * i / steps)) for i in range(steps + 1)]
    return out + back


def polar(cx, cy, r, angle):
    """The point r away from the center, angle degrees counterclockwise from the right."""
    a = math.radians(angle)
    return (cx + r * math.cos(a), cy + r * math.sin(a))


def petal(cx, cy, length, width, angle, fullness=0.6, steps=28):
    """A rounded petal from its base, fuller than a leaf the smaller fullness is."""
    a = math.radians(angle)
    shape = []
    for i in range(steps * 2):
        t = i / steps if i < steps else 2 - i / steps
        side = 1 if i < steps else -1
        along = t * length
        across = side * math.sin(math.pi * t) ** fullness * width / 2
        shape.append((cx + along * math.cos(a) - across * math.sin(a), cy + along * math.sin(a) + across * math.cos(a)))
    return shape


def rotate(points, angle, cx=CX, cy=CY):
    """A contour turned angle degrees counterclockwise around a center."""
    a = math.radians(angle)
    return [
        (cx + (x - cx) * math.cos(a) - (y - cy) * math.sin(a), cy + (x - cx) * math.sin(a) + (y - cy) * math.cos(a))
        for x, y in points
    ]


def mirrored(right):
    """A symmetric contour from its right half, drawn top to bottom, and the left half mirrored back up."""
    return right + [(2 * CX - x, y) for x, y in reversed(right)]


def bezier(p0, p1, p2, p3, steps=16):
    """The points of a cubic curve, without its last one so curves chain without repeats."""
    points = []
    for i in range(steps):
        t = i / steps
        u = 1 - t
        points.append(
            (
                u**3 * p0[0] + 3 * u * u * t * p1[0] + 3 * u * t * t * p2[0] + t**3 * p3[0],
                u**3 * p0[1] + 3 * u * u * t * p1[1] + 3 * u * t * t * p2[1] + t**3 * p3[1],
            )
        )
    return points


def rays(cx, cy, inner, outer, count, width, turn=0):
    """Tapered rays around a center, like a corona."""
    shapes = []
    for k in range(count):
        a = turn + 360 * k / count
        base_l, base_r = polar(cx, cy, inner, a - width), polar(cx, cy, inner, a + width)
        shapes.append(filled([base_l, polar(cx, cy, outer, a), base_r]))
    return shapes


# every sigil is a list of closed contours, counterclockwise shapes and clockwise holes
SIGILS = [
    # grace: the guidance of grace, a four pointed light inside a thin halo
    ("grace", [star(CX, CY, 290, 60)] + ring(CX, CY, 175, 145)),
    # ring: three broken arcs around a fracture, the order shattered
    (
        "ring",
        [
            arc(CX, CY, 270, 236, 100, 250),
            arc(CX, CY, 270, 236, 280, 430),
            arc(CX, CY, 200, 170, 130, 300),
            arc(CX, CY, 200, 170, 320, 470),
            arc(CX, CY, 130, 104, 0, 360),
            bar(CX, CY - 290, CX, CY + 290, 34),
        ],
    ),
    # rune: a staff with two branches, an old protective rune
    ("rune", [bar(CX, CY - 280, CX, CY + 280, 48), bar(CX, CY + 40, CX - 190, CY + 280, 44), bar(CX, CY + 40, CX + 190, CY + 280, 44)]),
    # herb: three leaves on a short stem
    (
        "herb",
        [
            leaf(CX, CY - 160, 380, 150, 90),
            leaf(CX, CY - 160, 330, 140, 130),
            leaf(CX, CY - 160, 330, 140, 50),
            bar(CX, CY - 290, CX, CY - 140, 40),
        ],
    ),
    # drop: a drop of blood
    ("drop", [drop(CX, CY - 20, 560)]),
    # key: a typewriter key, the save room's ribbon in its middle
    ("key", ring(CX, CY, 250, 200) + [circle(CX, CY, 90)]),
    # heart: a heart
    ("heart", [heart(CX, CY - 10, 520)]),
    # mask: a theater mask, tall, with slanted almond eyes and an open mouth cut out
    (
        "mask",
        [
            ellipse(CX, CY, 235, 300),
            leaf(CX - 175, CY + 60, 140, 70, 15),
            leaf(CX + 175, CY + 60, 140, 70, 165),
            ellipse(CX, CY - 150, 70, 45, clockwise=True),
        ],
    ),
    # sparkle: the glint of a star
    ("sparkle", [star(CX, CY, 300, 40), star(CX + 170, CY + 190, 90, 16)]),
    # the newer sigils run every filled contour clockwise and every hole counterclockwise
    # rot_flower: Malenia's scarlet aeonia in bloom, five broad petals over five younger ones, open
    # around a seed so the bloom reads even at one cell
    (
        "rot_flower",
        [filled(petal(*polar(CX, CY, 92, 90 + 72 * k), 228, 205, 90 + 72 * k, 0.55)) for k in range(5)]
        + [filled(petal(*polar(CX, CY, 84, 126 + 72 * k), 150, 120, 126 + 72 * k, 0.6)) for k in range(5)]
        + [filled(circle(CX, CY, 58))],
    ),
    # crescent: Ranni's dark moon, a slender crescent cradling her four pointed star
    (
        "crescent",
        [
            filled(crescent(CX - 50, CY, 290, -0.5)),
            filled(star(CX + 95, CY + 10, 150, 26)),
            filled(star(CX + 215, CY + 215, 62, 12)),
        ],
    ),
    # flame: three tongues licking up from one fire with a dark heart, Maliketh's black flame or
    # Mai's fire
    (
        "flame",
        [
            filled(
                bezier((300, 20), (150, 20), (50, 130), (60, 280))
                + bezier((60, 280), (70, 380), (110, 420), (130, 480))
                + bezier((130, 480), (180, 410), (210, 390), (230, 410))
                + bezier((230, 410), (210, 510), (250, 610), (310, 690))
                + bezier((310, 690), (340, 600), (390, 520), (380, 440))
                + bezier((380, 440), (420, 470), (450, 500), (480, 560))
                + bezier((480, 560), (570, 430), (565, 310), (540, 230))
                + bezier((540, 230), (500, 80), (400, 20), (300, 20))
            ),
            hole(drop(CX, 200, 240)),
        ],
    ),
    # wing: the angel's wing on Claire's jacket, a smooth leading edge from the shoulder to the tip,
    # six feathers scalloped back under it and a line of light between the coverts and the feathers
    (
        "wing",
        [
            filled(
                bezier((70, 300), (130, 560), (380, 650), (570, 640))
                + bezier((570, 640), (614, 613), (571, 548), (545, 545))
                + bezier((545, 545), (586, 508), (528, 448), (500, 450))
                + bezier((500, 450), (535, 404), (464, 353), (435, 360))
                + bezier((435, 360), (466, 307), (384, 264), (355, 275))
                + bezier((355, 275), (379, 219), (293, 185), (265, 200))
                + bezier((265, 200), (276, 145), (192, 131), (170, 150))
                + bezier((170, 150), (110, 150), (60, 220), (70, 300))
            ),
            hole(
                bezier((150, 330), (210, 520), (380, 590), (520, 600))
                + bezier((520, 600), (380, 560), (240, 480), (190, 330))
                + [(170, 320)]
            ),
        ],
    ),
    # badge: the RPD shield with its star cut through it
    (
        "badge",
        [
            filled(
                mirrored(
                    [(CX, 640)]
                    + bezier((CX, 640), (420, 640), (500, 600), (560, 560))
                    + bezier((560, 560), (560, 300), (480, 120), (CX, 10))
                )
            ),
            hole(star(CX, CY + 40, 175, 70, points=5)),
        ],
    ),
    # butterfly: Ada's butterfly, broad wings with an eye cut in each, smaller ones below, a slender
    # body and its antennae
    (
        "butterfly",
        [
            filled(tilted_ellipse(CX - 160, CY + 120, 165, 112, -32)),
            hole(circle(CX - 185, CY + 140, 42)),
            filled(tilted_ellipse(CX + 160, CY + 120, 165, 112, 32)),
            hole(circle(CX + 185, CY + 140, 42)),
            filled(tilted_ellipse(CX - 105, CY - 150, 105, 72, 38)),
            filled(tilted_ellipse(CX + 105, CY - 150, 105, 72, -38)),
            filled(ellipse(CX, CY - 10, 28, 230)),
            filled(bar(CX - 8, CY + 200, CX - 95, CY + 310, 18)),
            filled(bar(CX + 8, CY + 200, CX + 95, CY + 310, 18)),
        ],
    ),
    # tiara: the Scarlet Witch's crown, a tall blade in the middle and two horns curving up and out
    # from the band that joins them, a jewel cut in the blade
    (
        "tiara",
        [
            filled(mirrored([(CX, 660)] + bezier((CX, 660), (360, 480), (370, 300), (340, 120)) + [(CX, 90)])),
            hole([(CX, 400), (CX + 34, 330), (CX, 250), (CX - 34, 330)]),
            filled(
                bezier((60, 200), (200, 130), (400, 130), (540, 200))
                + bezier((540, 200), (520, 160), (510, 150), (500, 140))
                + bezier((500, 140), (400, 80), (200, 80), (100, 140))
                + bezier((100, 140), (90, 150), (80, 160), (60, 200))
            ),
            filled(
                bezier((330, 110), (470, 150), (560, 300), (540, 600))
                + bezier((540, 600), (500, 380), (440, 250), (330, 200))
            ),
            filled(
                bezier((270, 110), (130, 150), (40, 300), (60, 600))
                + bezier((60, 600), (100, 380), (160, 250), (270, 200))
            ),
        ],
    ),
    # eclipse: Shar's dark disc swallowing the light, a sliver of it left at the edge and a corona
    # of rays around it
    (
        "eclipse",
        [filled(circle(CX, CY, 175)), hole(crescent(CX + 10, CY, 150, -0.62))]
        + rays(CX, CY, 200, 295, 12, 7)
        + rays(CX, CY, 200, 250, 12, 5, turn=15),
    ),
    # blade: Psylocke's psychic knife, a long edge with a fuller cut down it over a curved guard
    (
        "blade",
        [
            filled(leaf(CX, CY - 150, 600, 126, 90)),
            hole(leaf(CX, CY - 60, 380, 34, 90)),
            filled(arc(CX, CY + 40, 200, 160, 232, 308)),
            filled(rect(CX - 30, CY - 300, CX + 30, CY - 150)),
            filled(circle(CX, CY - 318, 40)),
        ],
    ),
    # disc: Magik's stepping disc, a ring of fire with its runes at the four winds and the way
    # through in the middle
    (
        "disc",
        [filled(circle(CX, CY, 290)), hole(circle(CX, CY, 240))]
        + [filled(star(*polar(CX, CY, 165, 90 * k), 62, 20)) for k in range(4)]
        + [filled(star(CX, CY, 95, 32, turn=45))],
    ),
    # gem: a diamond with a facet cut into it
    (
        "gem",
        [
            filled([(CX, CY + 300), (CX + 230, CY + 50), (CX, CY - 300), (CX - 230, CY + 50)]),
            hole([(CX, CY + 190), (CX + 140, CY + 50), (CX, CY - 180), (CX - 140, CY + 50)]),
            filled([(CX, CY + 100), (CX + 60, CY + 50), (CX, CY - 60), (CX - 60, CY + 50)]),
        ],
    ),
    # fan: Mai's folding fan opened over its pivot
    (
        "fan",
        [filled(sector(CX, CY - 270, 90, 290, 590, 40 + 17 * k, 54 + 17 * k)) for k in range(6)] + [filled(circle(CX, CY - 270, 55))],
    ),
    # marigold: the gold of Grace in a flower, two rings of short petals around a hollow heart
    (
        "marigold",
        [filled(petal(*polar(CX, CY, 118, 360 * k / 12), 172, 92, 360 * k / 12, 0.5)) for k in range(12)]
        + [filled(petal(*polar(CX, CY, 96, 15 + 360 * k / 12), 118, 74, 15 + 360 * k / 12, 0.5)) for k in range(12)]
        + [filled(circle(CX, CY, 92)), hole(circle(CX, CY, 52)), filled(circle(CX, CY, 24))],
    ),
    # stars: Jill's S.T.A.R.S. star, a bold star with a smaller one inside its cut out heart
    (
        "stars",
        [
            filled(star(CX, CY + 10, 310, 130, points=5)),
            hole(star(CX, CY + 10, 190, 80, points=5)),
            filled(star(CX, CY + 10, 105, 44, points=5)),
        ],
    ),
    # raven: nobody wears it now, it keeps the place of the ones after it. A raven seen from below with its wings raised, its head and its tail
    (
        "raven",
        [
            filled(
                [(CX + 20, CY + 60), (CX + 150, CY + 200), (CX + 300, CY + 290), (CX + 250, CY + 150),
                 (CX + 285, CY + 140), (CX + 230, CY + 40), (CX + 260, CY + 30), (CX + 190, CY - 50),
                 (CX + 210, CY - 70), (CX + 60, CY - 70)]
            ),
            filled(
                [(CX - 20, CY + 60), (CX - 60, CY - 70), (CX - 210, CY - 70), (CX - 190, CY - 50),
                 (CX - 260, CY + 30), (CX - 230, CY + 40), (CX - 285, CY + 140), (CX - 250, CY + 150),
                 (CX - 300, CY + 290), (CX - 150, CY + 200)]
            ),
            filled(ellipse(CX, CY - 30, 70, 150)),
            filled(circle(CX, CY + 150, 62)),
            filled([(CX - 22, CY + 190), (CX, CY + 290), (CX + 22, CY + 190)]),
            filled([(CX - 45, CY - 150), (CX - 90, CY - 310), (CX, CY - 260), (CX + 90, CY - 310), (CX + 45, CY - 150)]),
        ],
    ),
    # monogram: Elizabeth's signature on every role, a script E like a reversed 3, two bowls open to
    # the right ending in round drops of ink and a short middle stroke, inside a thin ring
    (
        "monogram",
        [
            filled(circle(CX, CY, 298)),
            hole(circle(CX, CY, 266)),
            filled(arc(CX + 30, CY + 100, 135, 80, 35, 272)),
            filled(arc(CX + 30, CY - 110, 145, 92, 88, 325)),
            filled(circle(*polar(CX + 30, CY + 100, 107, 35), 34)),
            filled(circle(*polar(CX + 30, CY - 110, 118, 325), 36)),
            filled(bar(CX + 10, CY - 8, CX + 110, CY - 8, 44)),
            filled(circle(CX + 112, CY - 8, 26)),
        ],
    ),
    # kiss: her lipstick kiss, a full upper lip with its cupid's bow over a fuller lower lip, the
    # mouth line between them and a shine on the lower one
    (
        "kiss",
        [
            filled(
                mirrored(
                    [(CX, CY + 70)]
                    + bezier((CX, CY + 70), (CX + 40, CY + 145), (CX + 110, CY + 165), (CX + 150, CY + 130))
                    + bezier((CX + 150, CY + 130), (CX + 210, CY + 90), (CX + 260, CY + 40), (CX + 290, CY + 10))
                    + bezier((CX + 290, CY + 10), (CX + 200, CY + 30), (CX + 100, CY + 20), (CX, CY + 22))
                )
            ),
            filled(
                mirrored(
                    [(CX, CY - 8)]
                    + bezier((CX, CY - 8), (CX + 100, CY - 18), (CX + 200, CY - 8), (CX + 290, CY))
                    + bezier((CX + 290, CY), (CX + 245, CY - 125), (CX + 125, CY - 180), (CX, CY - 180))
                )
            ),
            hole(tilted_ellipse(CX + 105, CY - 95, 52, 18, 12)),
        ],
    ),
]


def charstring(contours):
    pen = T2CharStringPen(ADVANCE, None)
    for contour in contours:
        pen.moveTo(contour[0])
        for point in contour[1:]:
            pen.lineTo(point)
        pen.closePath()
    return pen.getCharString()


def build():
    names = [".notdef"] + [name for name, _ in SIGILS]
    builder = FontBuilder(EM, isTTF=False)
    builder.setupGlyphOrder(names)
    builder.setupCharacterMap({FIRST + i: name for i, (name, _) in enumerate(SIGILS)})
    strings = {".notdef": charstring([])}
    strings.update({name: charstring(contours) for name, contours in SIGILS})
    builder.setupCFF("YggdrasilSigils-Regular", {"FullName": "Yggdrasil Sigils"}, strings, {})
    builder.setupHorizontalMetrics({name: (ADVANCE, 0) for name in names})
    builder.setupHorizontalHeader(ascent=ASCENT, descent=DESCENT)
    builder.setupNameTable({"familyName": "Yggdrasil Sigils", "styleName": "Regular"})
    builder.setupOS2(sTypoAscender=ASCENT, sTypoDescender=DESCENT, usWinAscent=ASCENT, usWinDescent=-DESCENT)
    builder.setupPost(isFixedPitch=1)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    builder.save(OUT)
    for i, (name, _) in enumerate(SIGILS):
        print(f"U+{FIRST + i:X}  {name}")


if __name__ == "__main__":
    sys.exit(build())
