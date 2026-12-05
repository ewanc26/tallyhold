"""Citizen body: the shared base (face, neck, arms, hands) and the shirt, trousers and shoes.

The template has no body slot, so the base is drawn in the shirt layer. Garments
then sit over it. Coordinates are on the 16 by 24 canvas; feet are on row 23.
"""
from shading import OUTLINE, SKIN, WHITE, WOOD, GREY_DARK, GREY_LIGHT, GREY_MID, neutral, ramp_for


def paint_base(c):
    """Face, neck and bare arms. Shirts cover the arms where they have sleeves."""
    c.slab(4, 3, 8, 8, SKIN)
    c.set(5, 6, OUTLINE)
    c.set(10, 6, OUTLINE)
    c.rect(7, 9, 2, 1, SKIN.shade)
    c.rect(6, 11, 4, 1, SKIN.shade)
    c.slab(3, 12, 2, 6, SKIN)
    c.slab(11, 12, 2, 6, SKIN)


def _torso(c, ramp):
    c.slab(5, 12, 6, 5, ramp)


def _sleeves(c, ramp, end):
    """Sleeves down to row end (inclusive) on both arms."""
    c.slab(3, 12, 2, end - 11, ramp)
    c.slab(11, 12, 2, end - 11, ramp)


def paint_shirt(c, style, row):
    r = ramp_for(row["palette"])
    if style == 0:  # tee, short sleeves
        _torso(c, r)
        _sleeves(c, r, 14)
    elif style == 1:  # long sleeve with cuffs
        _torso(c, r)
        _sleeves(c, r, 17)
        c.rect(3, 16, 2, 1, r.shade)
        c.rect(11, 16, 2, 1, r.shade)
    elif style == 2:  # polo: collar and placket
        _torso(c, r)
        _sleeves(c, r, 14)
        c.rect(6, 12, 4, 1, r.highlight)
        c.rect(7, 13, 2, 2, r.shade)
    elif style == 3:  # striped tee
        _torso(c, r)
        _sleeves(c, r, 14)
        c.rect(5, 14, 6, 1, r.light)
        c.rect(5, 16, 6, 1, r.light)
    elif style == 4:  # hoodie: hood at the neck, drawstrings
        _torso(c, r)
        _sleeves(c, r, 17)
        c.rect(4, 11, 8, 2, r.shade)
        c.rect(7, 13, 1, 2, WHITE)
        c.rect(8, 13, 1, 2, WHITE)
    elif style == 5:  # vest: no sleeves, bare arms, two straps
        _torso(c, r)
        c.rect(6, 12, 1, 1, r.shade)
        c.rect(9, 12, 1, 1, r.shade)
    elif style == 6:  # jacket: long sleeves, grey lapels, buttons
        _torso(c, r)
        _sleeves(c, r, 17)
        c.rect(6, 12, 1, 3, GREY_LIGHT)
        c.rect(9, 12, 1, 3, GREY_LIGHT)
        c.set(7, 15, GREY_LIGHT)
        c.set(8, 15, GREY_LIGHT)
    elif style == 7:  # dress shirt: white, grey collar, tie in the swap colour
        white = neutral(WHITE, GREY_LIGHT, GREY_MID)
        _torso(c, white)
        _sleeves(c, white, 17)
        c.rect(6, 12, 4, 1, GREY_LIGHT)
        c.rect(7, 13, 2, 4, r.mid)
        c.set(7, 17, r.shade)
    elif style == 8:  # apron over a tee, straps across the shoulders
        _torso(c, r)
        _sleeves(c, r, 14)
        c.rect(6, 13, 4, 4, WOOD.light)
        c.rect(6, 13, 4, 1, WOOD.mid)
    else:  # knit jumper with a rib pattern
        _torso(c, r)
        _sleeves(c, r, 17)
        for y in range(13, 17):
            for x in range(5, 11):
                if (x + y) % 2 == 0:
                    c.set(x, y, r.light)


def paint_trousers(c, style, row):
    r = ramp_for(row["palette"])
    c.rect(4, 16, 8, 1, r.dark)
    if style == 0:  # long trousers
        c.slab(4, 17, 4, 5, r)
        c.slab(8, 17, 4, 5, r)
    elif style == 1:  # jeans: stitching down each leg
        c.slab(4, 17, 4, 5, r)
        c.slab(8, 17, 4, 5, r)
        c.set(5, 18, r.highlight)
        c.set(10, 18, r.highlight)
    elif style == 2:  # shorts, bare knees
        c.slab(4, 17, 4, 2, r)
        c.slab(8, 17, 4, 2, r)
        c.slab(4, 19, 4, 3, SKIN)
        c.slab(8, 19, 4, 3, SKIN)
    elif style == 3:  # cargo: side pockets
        c.slab(4, 17, 4, 5, r)
        c.slab(8, 17, 4, 5, r)
        c.rect(4, 18, 2, 3, r.shade)
        c.rect(10, 18, 2, 3, r.shade)
    elif style == 4:  # skirt: one panel with a hem
        c.slab(4, 17, 8, 5, r)
        c.rect(7, 17, 1, 4, r.shade)
        c.rect(4, 21, 8, 1, r.dark)
    else:  # pinstripe
        c.slab(4, 17, 4, 5, r)
        c.slab(8, 17, 4, 5, r)
        c.rect(5, 17, 1, 5, r.highlight)
        c.rect(9, 17, 1, 5, r.highlight)


def paint_shoes(c, style, row):
    r = ramp_for(row["palette"])
    for x in (3, 9):
        if style == 0:  # boots: dark leather, light toe
            c.slab(x, 21, 4, 3, WOOD)
            c.set(x + 1, 21, WOOD.highlight)
            c.rect(x, 23, 4, 1, WOOD.dark)
        elif style == 1:  # trainers: white upper, coloured sole
            c.slab(x, 21, 4, 3, neutral(WHITE, GREY_LIGHT, GREY_MID))
            c.rect(x, 23, 4, 1, r.mid)
        elif style == 2:  # dress shoes: black-grey with a shine
            c.slab(x, 22, 4, 2, neutral(GREY_LIGHT, GREY_MID, GREY_DARK))
            c.set(x + 1, 22, WHITE)
        else:  # sandals: bare feet with a coloured strap
            c.slab(x, 21, 4, 3, SKIN)
            c.rect(x, 22, 4, 1, r.mid)
            c.rect(x, 23, 4, 1, WOOD.dark)
