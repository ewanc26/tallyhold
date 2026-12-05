"""Citizen body: the body layer (face, neck, arms, legs, feet), then the shirt, trousers and shoes.

The body is the back-most layer, in the skin tone of its swap. Garments sit over it.
Coordinates are on the 16 by 24 canvas; feet are on row 23.

Legs and feet are in the body's tone, so bare knees (shorts) and bare feet (sandals) follow the
citizen's skin tone with no skin-tone variants of those garments.
"""
from pixels import Canvas
from shading import OUTLINE, SKIN_TONES, WHITE, WOOD, GREY_DARK, GREY_LIGHT, GREY_MID, neutral, ramp_for


def _draw_base(c, tone):
    """Face, neck and bare arms in one skin tone (a Ramp)."""
    c.slab(4, 3, 8, 8, tone)
    c.set(5, 6, OUTLINE)
    c.set(10, 6, OUTLINE)
    c.rect(7, 9, 2, 1, tone.shade)
    c.rect(6, 11, 4, 1, tone.shade)
    c.slab(3, 12, 2, 6, tone)
    c.slab(11, 12, 2, 6, tone)


def _draw_legs(c, tone):
    """Legs to the hem of the shortest trousers (row 20), then one row of foot on row 21.

    The feet stop at row 21 so the idle clip, which moves the body down a pixel, does not push the body's
    outline off the canvas. Shoes cover the rest of the foot, and sandals show this row above the strap.
    """
    c.slab(4, 17, 4, 4, tone)
    c.slab(8, 17, 4, 4, tone)
    c.rect(3, 21, 4, 1, tone.mid)
    c.rect(9, 21, 4, 1, tone.mid)


def paint_body(c, swap):
    """The body layer: the base in skin tone `swap`, outlined. Garments cover its torso."""
    _draw_base(c, SKIN_TONES[swap])
    _draw_legs(c, SKIN_TONES[swap])
    c.outline()


def body_cells(width, height):
    """The arm and face cells the body layer covers. Garments leave these to the body (trousers clear them)."""
    base = Canvas(width, height)
    _draw_base(base, SKIN_TONES[0])
    return frozenset((x, y) for y in range(height) for x in range(width) if base.get(x, y) is not None)


def leg_cells(width, height):
    """The leg and foot cells. Trousers and shorts leave these to the body, and their outlines skip them,
    so bare knees and feet are not outlined."""
    base = Canvas(width, height)
    _draw_legs(base, SKIN_TONES[0])
    return frozenset((x, y) for y in range(height) for x in range(width) if base.get(x, y) is not None)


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
        c.slab(4, 17, 4, 4, r)
        c.slab(8, 17, 4, 4, r)
    elif style == 1:  # jeans: stitching down each leg
        c.slab(4, 17, 4, 4, r)
        c.slab(8, 17, 4, 4, r)
        c.set(5, 18, r.highlight)
        c.set(10, 18, r.highlight)
    elif style == 2:  # shorts, bare knees
        c.slab(4, 17, 4, 2, r)  # the knees (rows 19 and 20) are left clear: the body's legs show through
    elif style == 3:  # cargo: side pockets
        c.slab(4, 17, 4, 4, r)
        c.slab(8, 17, 4, 4, r)
        c.rect(4, 18, 2, 3, r.shade)
        c.rect(10, 18, 2, 3, r.shade)
    elif style == 4:  # skirt: one panel with a hem
        c.slab(4, 17, 8, 4, r)
        c.rect(7, 17, 1, 4, r.shade)
        c.rect(4, 20, 8, 1, r.dark)
    else:  # pinstripe
        c.slab(4, 17, 4, 4, r)
        c.slab(8, 17, 4, 4, r)
        c.rect(5, 17, 1, 4, r.highlight)
        c.rect(9, 17, 1, 4, r.highlight)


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
        else:  # sandals: a coloured strap and sole over the body's bare foot
            c.rect(x, 22, 4, 1, r.mid)
            c.set(x + 1, 22, r.light)
            c.rect(x, 23, 4, 1, WOOD.dark)
