"""Amenity painters: gym equipment, park fixtures and lounge fixtures, 64 by 48.

Each fixture is one readable object, drawn in the slot box from the template and outlined.
"""
from shading import GLASS, GREY_DARK, GREY_LIGHT, GREY_MID, WHITE, WOOD, neutral, ramp, ramp_for

STONE = neutral(GREY_LIGHT, GREY_MID, GREY_DARK)
PORCELAIN = neutral(WHITE, GREY_LIGHT, GREY_MID)
LAMP = ramp(1).highlight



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
