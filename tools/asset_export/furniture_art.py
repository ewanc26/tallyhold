"""Furniture painters for desk, bed, sofa and plant. Each style is one readable silhouette.

Objects are 16 by 16 and sit on the bottom row (row 15). Wood uses the WOOD ramp.
Fabric and foliage take their hue from the variation's palette value, so the three
swaps per style differ. Front elevation: a surface only shows depth as a lit top band.
"""
import furniture_devices
from shading import GREY_DARK, GREY_LIGHT, GREY_MID, WHITE, WOOD, neutral, ramp_for


def _desk(c, style, row):
    r = ramp_for(row["palette"])
    if style == 0:  # plain desk
        c.slab(1, 8, 14, 3, r)
        c.rect(2, 11, 2, 4, WOOD.mid)
        c.rect(12, 11, 2, 4, WOOD.mid)
    elif style == 1:  # desk with a monitor on a stand
        c.slab(5, 2, 6, 5, neutral(GREY_LIGHT, GREY_MID, GREY_DARK))
        c.rect(6, 3, 4, 3, r.mid)
        c.set(6, 3, r.highlight)
        c.rect(7, 7, 2, 1, GREY_DARK)
        c.slab(1, 9, 14, 3, r)
        c.rect(2, 12, 2, 3, WOOD.mid)
        c.rect(12, 12, 2, 3, WOOD.mid)
    elif style == 2:  # desk with a drawer block
        c.slab(1, 8, 14, 3, r)
        c.slab(2, 11, 12, 4, WOOD)
        c.rect(2, 12, 12, 1, WOOD.shade)
        c.rect(7, 12, 2, 1, WOOD.light)
        c.set(6, 14, WOOD.light)
        c.set(9, 14, WOOD.light)
    else:  # desk lamp and a mug
        c.slab(1, 9, 14, 3, r)
        c.rect(12, 3, 3, 1, r.mid)
        c.slab(10, 4, 4, 2, r)
        c.rect(12, 6, 1, 3, GREY_DARK)
        c.rect(10, 9, 4, 1, GREY_DARK)
        c.slab(3, 6, 3, 3, neutral(WHITE, GREY_LIGHT, GREY_MID))
        c.rect(6, 7, 1, 1, GREY_LIGHT)
        c.rect(2, 12, 2, 3, WOOD.mid)
        c.rect(12, 12, 2, 3, WOOD.mid)
    c.outline()


def _bed(c, style, row):
    r = ramp_for(row["palette"])
    c.slab(1, 7, 2, 9, WOOD)  # headboard
    c.rect(3, 12, 12, 2, WOOD.mid)  # frame
    c.rect(3, 14, 1, 2, WOOD.dark)
    c.rect(13, 14, 1, 2, WOOD.dark)
    if style == 0:  # single: blanket and one pillow
        c.slab(3, 10, 12, 2, r)
        c.sphere(3, 8, 3, 2, neutral(WHITE, GREY_LIGHT, GREY_MID))
    elif style == 1:  # double: a taller headboard, two pillows, a wider blanket
        c.rect(1, 6, 2, 1, WOOD.light)
        c.slab(3, 9, 12, 3, r)
        c.sphere(3, 7, 4, 2, neutral(WHITE, GREY_LIGHT, GREY_MID))
        c.sphere(8, 7, 4, 2, neutral(WHITE, GREY_LIGHT, GREY_MID))
    else:  # quilted: banded blanket
        c.slab(3, 10, 12, 2, r)
        c.rect(6, 10, 1, 2, r.light)
        c.rect(10, 10, 1, 2, r.light)
        c.sphere(3, 8, 3, 2, neutral(WHITE, GREY_LIGHT, GREY_MID))
    c.outline()


def _sofa(c, style, row):
    r = ramp_for(row["palette"])
    c.slab(1, 9, 2, 5, r)  # left arm
    c.slab(13, 9, 2, 5, r)  # right arm
    if style == 0:  # two-seater with a cushion split
        c.slab(2, 6, 12, 4, r)
        c.slab(2, 10, 12, 3, r)
        c.rect(7, 10, 1, 3, r.shade)
    elif style == 1:  # armchair: narrower, deeper back
        c.slab(3, 5, 10, 5, r)
        c.slab(3, 10, 10, 3, r)
    elif style == 2:  # striped sofa
        c.slab(2, 6, 12, 4, r)
        c.slab(2, 10, 12, 3, r)
        for x in (5, 8, 11):
            c.rect(x, 7, 1, 2, r.light)
    else:  # tall-backed chesterfield with buttons
        c.slab(2, 3, 12, 7, r)
        c.slab(2, 10, 12, 3, r)
        for x, y in ((5, 5), (10, 5), (5, 8), (10, 8)):
            c.set(x, y, r.dark)
    c.rect(2, 13, 1, 2, WOOD.dark)
    c.rect(13, 13, 1, 2, WOOD.dark)
    c.outline()


def _bush(c, leaf):
    """A leafy bush: pointed blades fanning out of the pot, with gaps between them."""
    for x, y in ((3, 4), (12, 4), (2, 8), (13, 8), (6, 2), (10, 2), (8, 1)):
        c.blade(8, 11, x, y, leaf)


def _plant(c, style, row):
    pot = ramp_for(0)  # terracotta, whatever the swap
    leaf = ramp_for(row["palette"])
    leaves = {
        0: lambda: _bush(c, leaf),
        1: lambda: (c.rect(5, 2, 2, 10, leaf.mid), c.rect(8, 3, 2, 9, leaf.light),
                    c.rect(10, 4, 2, 8, leaf.shade)),
        2: lambda: (c.rect(7, 4, 2, 8, leaf.mid), c.rect(5, 7, 2, 2, leaf.mid),
                    c.rect(9, 5, 2, 2, leaf.mid)),
        3: lambda: (c.rect(3, 6, 10, 1, leaf.mid), c.rect(2, 8, 12, 1, leaf.light),
                    c.rect(3, 10, 10, 1, leaf.mid), c.rect(5, 4, 6, 1, leaf.shade)),
        4: lambda: (c.blade(7, 8, 3, 3, leaf), c.blade(7, 8, 12, 3, leaf),
                    c.blade(7, 6, 5, 1, leaf), c.blade(7, 6, 10, 1, leaf)),
    }
    if style == 4:
        c.rect(7, 6, 1, 6, ramp_for(3).mid)
        c.rect(4, 8, 2, 1, ramp_for(3).mid)
        c.rect(9, 9, 2, 1, ramp_for(3).mid)
    leaves[style]()
    c.slab(5, 12, 6, 4, pot)
    c.rect(4, 11, 8, 1, pot.light)
    c.outline()


def paint(c, slot, row):
    style = row["style"]
    if slot == "desk":
        _desk(c, style, row)
    elif slot == "bed":
        _bed(c, style, row)
    elif slot == "sofa":
        _sofa(c, style, row)
    elif slot == "plant":
        _plant(c, style, row)
    elif slot in ("television", "appliance"):
        furniture_devices.paint(c, slot, row)
    else:
        raise ValueError("furniture has no slot %r" % slot)
    return c
