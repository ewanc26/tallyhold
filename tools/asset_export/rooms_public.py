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
    """An elevator car: a framed cabin with a floor display, two doors and a button panel.

    The ten styles change the frame (swap colour, wood, brass, stripes, glass rail) and the
    door detail, so the speed tiers differ at a glance.
    """
    frame = ramp_for(row["palette"]) if style % 3 else STONE
    c.slab(62, 30, 16, 14, frame)
    c.rect(64, 31, 8, 2, GREY_DARK)  # floor display
    c.rect(65, 31, 3, 1, LAMP)
    c.rect(64, 34, 10, 9, STONE.mid)  # doors
    c.rect(68, 34, 1, 9, GREY_DARK)
    c.rect(65, 35, 2, 3, GLASS.mid)
    c.rect(70, 35, 2, 3, GLASS.mid)
    c.rect(75, 32, 2, 9, GREY_DARK)  # button panel
    c.set(75, 33, LAMP)
    c.set(76, 36, GREY_LIGHT)
    c.set(76, 38, GREY_LIGHT)
    if style == 1:  # wood-panelled car
        c.rect(62, 40, 16, 4, WOOD.mid)
        c.rect(62, 40, 16, 1, WOOD.light)
    elif style == 2:  # glass rail
        c.rect(62, 44, 16, 1, GLASS.mid)
    elif style == 3:  # brass trim round the doors
        c.rect(63, 33, 12, 1, ramp(1).highlight)
        c.rect(63, 43, 12, 1, ramp(1).shade)
    elif style == 4:  # striped frame
        for y in (38, 40, 42):
            c.rect(62, y, 16, 1, frame.light)
    elif style == 5:  # lit ribbon on the ceiling
        c.rect(63, 31, 2, 1, LAMP)
        c.rect(70, 31, 4, 1, LAMP)
    elif style == 6:  # mirror panel on the back wall
        c.rect(72, 34, 3, 9, PORCELAIN.light)
    elif style == 7:  # handrail
        c.rect(63, 42, 11, 1, GREY_LIGHT)
    elif style == 8:  # up arrow above the doors
        c.set(70, 32, LAMP)
        c.rect(69, 32, 1, 1, LAMP)
    else:  # fast tier: red stripe across the frame
        c.rect(62, 35, 16, 1, ramp(0).mid)
    c.rect(68, 44, 4, 1, GREY_DARK)
    c.outline()


def _gym(c, style, row):
    tint = ramp_for(row["palette"])
    if style == 0:  # treadmill: deck, rails and a console
        c.slab(3, 40, 18, 3, STONE)
        c.rect(3, 43, 18, 1, GREY_DARK)
        c.rect(5, 29, 2, 11, GREY_DARK)
        c.rect(16, 29, 2, 11, GREY_DARK)
        c.rect(5, 26, 13, 3, GREY_LIGHT)
        c.rect(8, 27, 6, 2, GLASS.mid)
    elif style == 1:  # dumbbell rack on two shelves
        c.rect(4, 32, 20, 1, WOOD.mid)
        c.rect(4, 40, 20, 1, WOOD.mid)
        for x in (6, 11, 16):
            c.rect(x, 33, 6, 1, GREY_LIGHT)
            c.sphere(x - 2, 31, 3, 3, tint)
            c.sphere(x + 5, 31, 3, 3, tint)
            c.rect(x, 36, 6, 1, GREY_LIGHT)
            c.sphere(x - 1, 38, 2, 2, tint)
    elif style == 2:  # bench with a barbell and plates
        c.slab(4, 40, 16, 3, tint)
        c.rect(6, 43, 2, 4, GREY_DARK)
        c.rect(14, 43, 2, 4, GREY_DARK)
        c.rect(8, 33, 1, 8, GREY_DARK)
        c.rect(15, 33, 1, 8, GREY_DARK)
        c.rect(4, 32, 16, 1, GREY_LIGHT)
        c.sphere(2, 30, 4, 5, neutral(GREY_MID, GREY_DARK, GREY_DARK))
        c.sphere(18, 30, 4, 5, neutral(GREY_MID, GREY_DARK, GREY_DARK))
    elif style == 3:  # exercise bike
        c.sphere(3, 34, 12, 12, STONE)  # wheel
        c.sphere(6, 37, 6, 6, neutral(GREY_MID, GREY_DARK, GREY_DARK))
        c.set(8, 39, GREY_DARK)
        c.rect(8, 30, 4, 2, tint.mid)  # saddle
        c.rect(10, 32, 2, 4, GREY_DARK)  # frame
        c.rect(14, 26, 2, 12, GREY_DARK)  # handlebar post
        c.rect(12, 25, 5, 2, tint.mid)
    elif style == 4:  # rowing machine: rail, seat and a handle
        c.slab(4, 42, 20, 3, STONE)
        c.rect(6, 36, 16, 1, GREY_DARK)
        c.sphere(8, 33, 5, 4, tint)
        c.rect(18, 30, 2, 12, GREY_DARK)
    else:  # punch bag hung from a frame
        c.rect(12, 24, 1, 10, GREY_LIGHT)
        c.sphere(8, 32, 9, 12, tint)
        c.rect(5, 44, 14, 2, GREY_DARK)
    c.outline()


def _park(c, style, row):
    tint = ramp_for(row["palette"])
    if style == 0:  # bench with slats and legs
        c.rect(28, 30, 14, 2, WOOD.mid)  # backrest
        c.rect(28, 30, 14, 1, WOOD.light)
        c.rect(28, 36, 14, 2, WOOD.mid)  # seat
        c.rect(28, 36, 14, 1, WOOD.light)
        c.rect(29, 38, 1, 8, WOOD.dark)
        c.rect(40, 38, 1, 8, WOOD.dark)
        c.rect(29, 32, 1, 4, WOOD.dark)
        c.rect(40, 32, 1, 4, WOOD.dark)
    elif style == 1:  # tree: trunk and round canopy
        c.rect(34, 40, 3, 8, WOOD.mid)
        c.sphere(28, 30, 14, 12, tint)
    elif style == 2:  # fountain: basin, water, spout
        c.rect(28, 42, 14, 5, STONE.mid)
        c.rect(30, 43, 10, 2, GLASS.mid)
        c.rect(35, 36, 2, 6, GLASS.light)
        c.sphere(33, 34, 6, 3, GLASS)
    elif style == 3:  # lamp post with a glowing head
        c.rect(35, 32, 1, 16, GREY_DARK)
        c.sphere(33, 29, 5, 4, STONE)
        c.set(35, 30, LAMP)
    elif style == 4:  # bin with a lid
        c.rect(31, 37, 8, 10, GREY_MID)
        c.rect(31, 40, 8, 1, GREY_DARK)
        c.rect(30, 36, 10, 2, tint.mid)
    else:  # flower bed with blooms
        c.rect(28, 44, 14, 4, WOOD.mid)
        c.sphere(29, 38, 4, 4, ramp(7))
        c.sphere(35, 36, 4, 4, ramp(1))
        c.sphere(38, 40, 4, 4, ramp(5))
    c.outline()


def _lounge(c, style, row):
    tint = ramp_for(row["palette"])
    if style == 0:  # armchair
        c.slab(47, 34, 12, 8, tint)
        c.slab(46, 40, 14, 4, tint)
        c.slab(46, 38, 2, 6, tint)
        c.slab(58, 38, 2, 6, tint)
        c.rect(47, 44, 1, 2, WOOD.dark)
        c.rect(57, 44, 1, 2, WOOD.dark)
    elif style == 1:  # floor lamp
        c.rect(52, 32, 1, 14, GREY_DARK)
        c.slab(49, 30, 7, 3, tint)
        c.rect(50, 46, 4, 1, GREY_DARK)
    elif style == 2:  # coffee table with two mugs
        c.slab(46, 40, 14, 3, WOOD)
        c.rect(47, 43, 1, 4, WOOD.dark)
        c.rect(58, 43, 1, 4, WOOD.dark)
        c.rect(49, 37, 3, 3, PORCELAIN.mid)
        c.rect(54, 37, 3, 3, tint.mid)
    elif style == 3:  # side table with a potted plant
        c.slab(48, 42, 10, 2, WOOD)
        c.rect(49, 44, 1, 3, WOOD.dark)
        c.rect(56, 44, 1, 3, WOOD.dark)
        c.slab(50, 38, 6, 4, ramp(0))
        c.sphere(48, 32, 10, 7, ramp(3))
    elif style == 4:  # tall bar stool
        c.sphere(49, 36, 9, 3, tint)
        c.rect(53, 39, 1, 7, GREY_DARK)
        c.rect(49, 46, 9, 1, GREY_DARK)
    else:  # magazine rack with coloured covers
        c.slab(47, 32, 12, 15, WOOD)
        for i, x in enumerate(range(48, 58, 2)):
            c.rect(x, 34 + i % 2, 2, 12 - i % 2, ramp(i * 3 % 8).mid)
    c.outline()


def amenity(c, slot, row):
    style = row["style"]
    if slot == "gym_equipment":
        _gym(c, style, row)
    elif slot == "park_fixture":
        _park(c, style, row)
    elif slot == "lounge_fixture":
        _lounge(c, style, row)
    else:
        raise ValueError("amenity has no slot %r" % slot)
    return c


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
