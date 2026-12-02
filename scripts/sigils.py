#!/usr/bin/env python3
"""Builds fonts/EldentreeSigils.otf, the franchise sigils as real glyphs one cell wide.

The sigils live in the Supplementary Private Use Area B from U+10E000, which no Nerd Font uses, and
core/sigils swaps them in for a skin's Nerd Font glyphs once Ghostty can draw them.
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

OUT = os.path.join(os.path.dirname(__file__), "..", "fonts", "EldentreeSigils.otf")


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
    # sparkle: the glint of a spotlight
    ("sparkle", [star(CX, CY, 300, 40), star(CX + 170, CY + 190, 90, 16)]),
    # the newer sigils run every filled contour clockwise and every hole counterclockwise
    # rot_flower: Malenia's scarlet rot in bloom, five petals opening
    ("rot_flower", [filled(leaf(CX, CY, 280, 170, 90 + 72 * k)) for k in range(5)] + [filled(circle(CX, CY, 70))]),
    # crescent: Ranni's dark moon with two stars beside it
    (
        "crescent",
        [filled(crescent(CX - 40, CY, 270, -0.3)), filled(star(CX + 190, CY + 170, 80, 16)), filled(star(CX + 150, CY - 90, 50, 10))],
    ),
    # flame: a flame with a tongue of dark at its heart, Maliketh's black flame or Triss's fire
    ("flame", [filled(flame(CX, CY + 10, 600)), hole(flame(CX, CY - 80, 260))]),
    # wing: an angel's wing, the one on Claire's jacket, feathers hanging from a curved bone
    (
        "wing",
        [filled(leaf(95 + 95 * k, 430 + 30 * k, 330 + 75 * k, 115, 258 - 3 * k)) for k in range(5)]
        + [filled(tilted_ellipse(320, 500, 265, 65, 17))],
    ),
    # badge: a police star inside its ring, the RPD
    ("badge", [filled(circle(CX, CY, 285)), hole(circle(CX, CY, 240)), filled(star(CX, CY, 215, 88, points=5))]),
    # butterfly: Ada's butterfly, broad wings above, smaller ones below and a slender body
    (
        "butterfly",
        [
            filled(tilted_ellipse(CX - 145, CY + 120, 160, 100, -35)),
            filled(tilted_ellipse(CX + 145, CY + 120, 160, 100, 35)),
            filled(tilted_ellipse(CX - 110, CY - 150, 110, 70, 35)),
            filled(tilted_ellipse(CX + 110, CY - 150, 110, 70, -35)),
            filled(ellipse(CX, CY, 26, 250)),
        ],
    ),
    # tiara: the Scarlet Witch's crown, a tall point flanked by two curving horns
    (
        "tiara",
        [
            filled(
                [
                    (40, 100), (560, 100), (560, 170), (470, 430), (400, 240), (CX, 640),
                    (200, 240), (130, 430), (40, 170),
                ]
            )
        ],
    ),
    # eclipse: Shar's dark disc inside its violet ring
    ("eclipse", [filled(circle(CX, CY, 285)), hole(circle(CX, CY, 220)), filled(circle(CX + 45, CY + 35, 150))]),
    # blade: Psylocke's psychic knife, a long edge over a guard and pommel
    (
        "blade",
        [
            filled(leaf(CX, CY - 150, 590, 120, 90)),
            filled(rect(CX - 150, CY - 175, CX + 150, CY - 130)),
            filled(rect(CX - 30, CY - 290, CX + 30, CY - 175)),
            filled(circle(CX, CY - 305, 40)),
        ],
    ),
    # disc: Magik's stepping disc, a ring of runes around the way through
    (
        "disc",
        [filled(circle(CX, CY, 285)), hole(circle(CX, CY, 235))]
        + [filled(star(CX + 170 * math.cos(2 * math.pi * k / 8), CY + 170 * math.sin(2 * math.pi * k / 8), 40, 14)) for k in range(8)],
    ),
    # gem: Raven's chakra gem, a diamond with a facet cut into it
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
    builder.setupCFF("EldentreeSigils-Regular", {"FullName": "Eldentree Sigils"}, strings, {})
    builder.setupHorizontalMetrics({name: (ADVANCE, 0) for name in names})
    builder.setupHorizontalHeader(ascent=ASCENT, descent=DESCENT)
    builder.setupNameTable({"familyName": "Eldentree Sigils", "styleName": "Regular"})
    builder.setupOS2(sTypoAscender=ASCENT, sTypoDescender=DESCENT, usWinAscent=ASCENT, usWinDescent=-DESCENT)
    builder.setupPost(isFixedPitch=1)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    builder.save(OUT)
    for i, (name, _) in enumerate(SIGILS):
        print(f"U+{FIRST + i:X}  {name}")


if __name__ == "__main__":
    sys.exit(build())
