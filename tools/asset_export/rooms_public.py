"""Lobby and amenity painters.

Lobby (96 by 48): a background with no outline (an environment tile), a floor spread for each kind of room (see rooms_floor.py), an elevator shaft
(an open or closed structure, not outlined) and a car (outlined, ten designs by style).
Amenity (64 by 48): gym, park and lounge fixtures, each one readable object, outlined.
"""
import rooms_floor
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


def _doors(c, pose):
    """The two car doors: closed at pose 0 (the static sprite), half open at 1, open at 2.
    The gap between them is the dark shaft behind the car.
    """
    if pose == 0:
        c.rect(61, 30, 6, 13, GREY_MID)  # left door
        c.rect(69, 30, 6, 13, GREY_MID)  # right door
        c.rect(67, 30, 2, 13, GREY_DARK)  # centre seam
        c.rect(62, 32, 4, 6, GLASS.mid)  # door windows
        c.rect(70, 32, 4, 6, GLASS.mid)
    elif pose == 1:
        c.rect(61, 30, 4, 13, GREY_MID)
        c.rect(71, 30, 4, 13, GREY_MID)
        c.rect(65, 30, 6, 13, GREY_DARK)  # gap
        c.rect(62, 32, 2, 6, GLASS.mid)
        c.rect(72, 32, 2, 6, GLASS.mid)
    else:
        c.rect(61, 30, 2, 13, GREY_MID)
        c.rect(73, 30, 2, 13, GREY_MID)
        c.rect(63, 30, 10, 13, GREY_DARK)  # gap


def _car(c, style, row):
    """An elevator car inside its 20 by 18 box (x 60 to 79, y 26 to 43): a framed cabin, a
    one-row floor display along the top, two doors with a centre seam, and a button panel on
    the right. The ten styles change the frame (swap colour, wood, brass, stripes, glass rail)
    and add one detail, so the speed tiers differ.
    """
    frame = ramp_for(row["palette"]) if style % 3 else STONE
    c.slab(60, 26, 20, 18, frame)
    c.rect(61, 27, 18, 16, STONE.mid)  # cabin interior
    c.rect(62, 28, 6, 1, GREY_DARK)  # floor display: one row
    c.rect(63, 28, 2, 1, LAMP)
    _doors(c, row.get("pose", 0))
    c.rect(75, 30, 1, 13, GREY_LIGHT)  # wall between doors and panel
    c.rect(76, 30, 3, 13, GREY_DARK)  # button panel
    c.set(77, 31, LAMP)  # lit button
    for y in (33, 35, 37):
        c.set(77, y, GREY_LIGHT)
    if style == 1:  # wood-panelled car: a wood band along the floor
        c.rect(61, 42, 18, 1, WOOD.mid)
        c.rect(61, 41, 18, 1, WOOD.light)
    elif style == 2:  # glass rail
        c.rect(61, 42, 18, 1, GLASS.mid)
    elif style == 3:  # brass trim round the doors
        c.rect(61, 29, 18, 1, ramp(1).highlight)
        c.rect(61, 42, 18, 1, ramp(1).shade)
    elif style == 4:  # striped frame: stripes on both side posts
        for y in (28, 31, 34, 37, 40):
            c.set(60, y, frame.light)
            c.set(79, y, frame.light)
    elif style == 5:  # lit ribbon on the ceiling
        c.rect(61, 27, 4, 1, LAMP)
        c.rect(70, 27, 4, 1, LAMP)
    elif style == 6:  # mirror strip under the button panel
        c.rect(76, 41, 3, 1, PORCELAIN.light)
    elif style == 7:  # handrail
        c.rect(61, 40, 6, 1, GREY_LIGHT)
        c.rect(69, 40, 6, 1, GREY_LIGHT)
    elif style == 8:  # up arrow above the doors
        c.set(70, 28, LAMP)
        c.rect(69, 28, 3, 1, LAMP)
    else:  # fast tier: red stripe along the floor
        c.rect(61, 42, 18, 1, ramp(0).mid)
    c.outline()


def lobby(c, slot, row):
    style = row["style"]
    if slot == "background":
        _background(c, style, row)
        rooms_floor.ceiling(c)
    elif slot == "shaft":
        _shaft(c, style, row)
    elif slot == "furniture":
        rooms_floor.lobby_furniture(c, row)
    elif slot == "car":
        _car(c, style, row)
    elif slot == "floor":
        rooms_floor.paint(c, slot, row)
    else:
        raise ValueError("lobby has no slot %r" % slot)
    return c
