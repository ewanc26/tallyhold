"""Furniture painters for the television and kitchen appliances. Front elevation, 16 by 16.

Casings are neutral greys with a white fridge. Screens take the swap's hue, so the
three swaps of a style show different screen tints. Accents use the palette too.
"""
from shading import GREY_DARK, GREY_LIGHT, GREY_MID, WHITE, WOOD, neutral, ramp_for

CASE = neutral(GREY_LIGHT, GREY_MID, GREY_DARK)
ENAMEL = neutral(WHITE, GREY_LIGHT, GREY_MID)


def _television(c, style, row):
    screen = ramp_for(row["palette"])
    if style == 0:  # cathode-ray set on a small stand
        c.slab(3, 3, 10, 8, CASE)
        c.rect(4, 4, 6, 5, screen.mid)
        c.rect(4, 4, 6, 1, screen.highlight)
        c.set(11, 5, GREY_DARK)
        c.set(11, 7, GREY_DARK)
        c.rect(5, 11, 6, 1, GREY_DARK)
        c.rect(4, 12, 2, 2, GREY_DARK)
        c.rect(10, 12, 2, 2, GREY_DARK)
    elif style == 1:  # flat screen: thin bezel and a stand
        c.rect(1, 4, 14, 7, GREY_DARK)
        c.rect(2, 5, 12, 5, screen.mid)
        c.rect(2, 5, 12, 1, screen.highlight)
        c.rect(6, 11, 4, 1, GREY_MID)
        c.rect(5, 12, 6, 1, GREY_DARK)
    else:  # wooden set with rabbit-ear antennae
        c.slab(3, 5, 10, 7, WOOD)
        c.rect(4, 6, 6, 5, screen.mid)
        c.rect(4, 6, 6, 1, screen.highlight)
        c.set(11, 7, GREY_LIGHT)
        c.rect(5, 12, 6, 1, WOOD.dark)
        for x, y in ((6, 4), (5, 3), (4, 2), (3, 1), (9, 4), (10, 3), (11, 2), (12, 1)):
            c.set(x, y, GREY_DARK)
    c.outline()


def _appliance(c, style, row):
    accent = ramp_for(row["palette"])
    if style == 0:  # fridge-freezer: split door, two handles
        c.slab(4, 2, 8, 14, ENAMEL)
        c.rect(4, 8, 8, 1, GREY_MID)
        c.rect(10, 4, 1, 3, GREY_DARK)
        c.rect(10, 9, 1, 4, GREY_DARK)
        c.rect(5, 15, 6, 1, GREY_DARK)
    elif style == 1:  # cooker: hob with burners, oven window
        c.slab(3, 5, 10, 10, CASE)
        c.rect(4, 6, 8, 1, GREY_DARK)
        c.set(5, 6, accent.mid)
        c.set(10, 6, accent.mid)
        c.rect(5, 9, 6, 4, GREY_DARK)
        c.rect(6, 10, 4, 2, accent.shade)
        c.rect(4, 14, 8, 1, GREY_DARK)
    elif style == 2:  # microwave: a window, a keypad
        c.slab(2, 6, 12, 7, ENAMEL)
        c.rect(3, 7, 8, 5, GREY_DARK)
        c.rect(4, 8, 6, 3, accent.shade)
        c.rect(12, 7, 1, 5, GREY_MID)
        c.rect(3, 12, 8, 1, GREY_LIGHT)
    else:  # front-loading washing machine with a porthole
        c.slab(3, 2, 10, 13, ENAMEL)
        c.rect(4, 3, 8, 1, accent.mid)
        c.sphere(5, 6, 6, 6, neutral(GREY_LIGHT, GREY_MID, GREY_DARK))
        c.sphere(6, 7, 4, 4, accent)
    c.outline()


def paint(c, slot, row):
    if slot == "television":
        _television(c, row["style"], row)
    elif slot == "appliance":
        _appliance(c, row["style"], row)
    return c
