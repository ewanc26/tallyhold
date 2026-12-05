"""Lobby and amenity painters.

Lobby (96 by 48): a background with no outline (an environment tile), an elevator shaft
(an open or closed structure, not outlined) and a car (outlined, ten designs by style).
Amenity (64 by 48): gym, park and lounge fixtures, each one readable object, outlined.
"""
from shading import GLASS, GREY_DARK, GREY_LIGHT, GREY_MID, WHITE, WOOD, neutral, ramp, ramp_for

STONE = neutral(GREY_LIGHT, GREY_MID, GREY_DARK)
PORCELAIN = neutral(WHITE, GREY_LIGHT, GREY_MID)
LAMP = ramp(1).highlight


def _background(c, style, row):
    tint = ramp_for(row["palette"])
    wall = neutral(15, 14, 12)
    c.rect(0, 0, 96, 36, wall.mid)
    c.rect(0, 0, 96, 1, wall.light)
    floor_a = STONE.light
    floor_b = STONE.mid
    if style == 0:  # marble: panels on the wall, a chequered floor
        for x in range(0, 96, 24):
            c.rect(x + 1, 3, 22, 30, wall.light)
            c.rect(x, 2, 1, 32, wall.shade)
        for y in range(36, 48, 3):
            for x in range(0, 96, 6):
                c.rect(x + ((y // 3) % 2) * 3, y, 3, 3, floor_a if (x // 6) % 2 else floor_b)
    elif style == 1:  # wood panels and planks
        for x in range(0, 60, 12):
            c.rect(x, 0, 1, 36, WOOD.dark)
        c.rect(0, 36, 96, 12, WOOD.mid)
        for y in range(38, 48, 3):
            c.rect(0, y, 96, 1, WOOD.shade)
    elif style == 2:  # brick wall with a tinted skirting
        for row_i, y in enumerate(range(2, 34, 4)):
            c.rect(0, y, 96, 1, wall.shade)
            off = 0 if row_i % 2 == 0 else 4
            for x in range(off, 96, 8):
                c.rect(x, y + 1, 1, 3, wall.shade)
        c.rect(0, 33, 96, 3, tint.mid)
        c.rect(0, 36, 96, 12, floor_b)
    else:  # striped modern wall in the swap's hue
        for x in range(0, 96, 6):
            c.rect(x, 0, 3, 36, tint.light)
        c.rect(0, 36, 96, 12, STONE.dark)
        c.rect(0, 36, 96, 1, STONE.light)


def _shaft(c, style, row):
    if style == 0:  # closed doors: two panels with a seam and handles
        c.rect(60, 0, 20, 48, STONE.mid)
        c.rect(60, 0, 1, 48, STONE.light)
        c.rect(69, 0, 2, 48, GREY_DARK)
        c.rect(66, 22, 1, 3, GREY_LIGHT)
        c.rect(72, 22, 1, 3, GREY_LIGHT)
    else:  # open shaft: rails, cables and a landing ledge
        c.rect(60, 0, 20, 48, GREY_DARK)
        c.rect(64, 0, 1, 48, GREY_LIGHT)
        c.rect(75, 0, 1, 48, GREY_LIGHT)
        c.rect(60, 0, 2, 48, GREY_MID)
        c.rect(78, 0, 2, 48, GREY_MID)
        c.rect(60, 36, 20, 2, STONE.light)


def _car(c, style, row):
    """An elevator car inside its 16 by 14 box: a framed cabin, a one-row floor display,
    two doors with a centre seam and a three-button panel. The ten styles change the frame
    (swap colour, wood, brass, stripes, glass rail) and one detail, so the speed tiers differ.
    """
    frame = ramp_for(row["palette"]) if style % 3 else STONE
    c.slab(62, 30, 16, 14, frame)
    c.rect(64, 31, 10, 1, GREY_DARK)  # floor display
    c.rect(65, 31, 3, 1, LAMP)
    c.rect(63, 33, 10, 10, STONE.mid)  # doors
    c.rect(67, 33, 1, 10, GREY_DARK)  # centre seam
    c.rect(64, 35, 2, 4, GLASS.mid)
    c.rect(69, 35, 2, 4, GLASS.mid)
    c.rect(74, 32, 3, 9, GREY_DARK)  # button panel
    c.set(75, 33, LAMP)
    c.set(75, 35, GREY_LIGHT)
    c.set(75, 37, GREY_LIGHT)
    if style == 1:  # wood-panelled car: a wood band along the floor
        c.rect(62, 42, 16, 2, WOOD.mid)
        c.rect(62, 42, 16, 1, WOOD.light)
    elif style == 2:  # glass rail
        c.rect(62, 43, 16, 1, GLASS.mid)
    elif style == 3:  # brass trim round the doors
        c.rect(62, 32, 12, 1, ramp(1).highlight)
        c.rect(62, 43, 12, 1, ramp(1).shade)
    elif style == 4:  # striped frame: stripes on both side posts
        for y in (33, 36, 39, 42):
            c.set(62, y, frame.light)
            c.set(77, y, frame.light)
    elif style == 5:  # lit ribbon on the ceiling
        c.rect(63, 32, 2, 1, LAMP)
        c.rect(70, 32, 4, 1, LAMP)
    elif style == 6:  # mirror strip under the button panel
        c.rect(74, 41, 3, 2, PORCELAIN.light)
    elif style == 7:  # handrail
        c.rect(63, 42, 10, 1, GREY_LIGHT)
    elif style == 8:  # up arrow above the doors
        c.set(70, 32, LAMP)
        c.rect(69, 32, 1, 1, LAMP)
    else:  # fast tier: red stripe along the floor
        c.rect(62, 42, 16, 1, ramp(0).mid)
    c.outline()


def lobby(c, slot, row):
    style = row["style"]
    if slot == "background":
        _background(c, style, row)
    elif slot == "shaft":
        _shaft(c, style, row)
    elif slot == "car":
        _car(c, style, row)
    else:
        raise ValueError("lobby has no slot %r" % slot)
    return c
