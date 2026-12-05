"""Office and home room painters. Each slot draws one element inside its box in the template.

Office: a window (signage slot, top left), wall decor (decor slot, top right) and a desk bay
(desk_bay slot) that holds the desk, its chair and the door at the right end.
Home: a bed (bed slot), wall decor (decor slot) and personal items on the floor (personal slot).
Rooms are 64 by 48. Floors sit on the bottom rows. Fabric and wall tones come from the palette;
wood and metal use the fixed ramps in shading.py.
"""
from shading import GLASS, GREY_DARK, GREY_LIGHT, GREY_MID, WHITE, WOOD, neutral, ramp, ramp_for

FRAME = neutral(GREY_LIGHT, GREY_MID, GREY_DARK)
PORCELAIN = neutral(WHITE, GREY_LIGHT, GREY_MID)


def _window(c, style, row):
    tint = ramp_for(row["palette"])
    c.rect(8, 2, 20, 6, FRAME.mid)  # frame
    c.rect(9, 3, 18, 4, GLASS.mid)  # glass
    c.rect(9, 3, 18, 1, GLASS.highlight)
    c.rect(17, 3, 1, 4, FRAME.mid)  # mullion
    if style == 0:  # plain two-pane window
        pass
    elif style == 1:  # half-drawn blind
        c.rect(9, 3, 18, 2, tint.light)
        c.rect(9, 5, 18, 1, tint.shade)
    elif style == 2:  # clouds in the sky
        c.rect(11, 4, 4, 1, WHITE)
        c.rect(20, 6, 4, 1, WHITE)
    else:  # sill with a small plant
        c.rect(8, 8, 20, 1, FRAME.light)
        c.rect(12, 6, 2, 2, ramp(3).mid)
        c.rect(12, 5, 1, 1, ramp(3).light)
    c.outline()


def _decor_office(c, style, row):
    tint = ramp_for(row["palette"])
    if style == 0:  # wall clock
        c.sphere(50, 7, 10, 10, PORCELAIN)
        c.rect(54, 9, 1, 3, GREY_DARK)
        c.rect(54, 11, 2, 1, GREY_DARK)
    elif style == 1:  # notice board with pinned notes
        c.slab(45, 7, 14, 11, WOOD)
        c.rect(47, 9, 10, 7, tint.light)
        for x, y in ((48, 10), (53, 11), (50, 14)):
            c.set(x, y, tint.mid)
    elif style == 2:  # framed picture of a hill
        c.slab(46, 6, 12, 10, WOOD)
        c.rect(48, 8, 8, 6, ramp(5).mid)
        c.rect(48, 12, 8, 2, ramp(3).mid)
    else:  # whiteboard with a marker tray
        c.slab(45, 7, 14, 10, PORCELAIN)
        c.rect(46, 10, 8, 1, tint.mid)
        c.rect(46, 13, 5, 1, GREY_DARK)
        c.rect(47, 16, 12, 1, FRAME.mid)
    c.outline()


def _desk_bay(c, style, row):
    top = ramp_for(row["palette"])
    # desk: top with two legs
    c.slab(6, 34, 36, 3, top)
    c.rect(7, 37, 2, 7, WOOD.mid)
    c.rect(38, 37, 2, 7, WOOD.mid)
    # chair: back, seat, legs
    c.slab(42, 30, 6, 6, neutral(GREY_MID, GREY_DARK, GREY_DARK))
    c.rect(41, 36, 8, 2, GREY_DARK)
    c.rect(42, 38, 1, 6, GREY_DARK)
    c.rect(48, 38, 1, 6, GREY_DARK)
    if style == 1:  # two desks (a second top at the far end)
        c.slab(10, 40, 10, 2, top)
    if style == 2:  # a monitor and a lamp on the desk
        c.rect(12, 27, 1, 1, GREY_DARK)
        c.slab(11, 28, 8, 6, neutral(GREY_LIGHT, GREY_MID, GREY_DARK))
        c.rect(12, 29, 6, 4, GLASS.mid)
        c.rect(14, 34, 2, 1, GREY_DARK)
    if style == 3:  # a plant and a filing cabinet
        c.rect(9, 36, 3, 1, ramp(3).mid)
        c.rect(10, 31, 2, 5, ramp(3).mid)
        c.slab(24, 31, 6, 8, neutral(GREY_LIGHT, GREY_MID, GREY_DARK))
    # door at the right end of the bay
    c.rect(51, 29, 9, 1, WOOD.dark)
    c.slab(52, 30, 7, 14, WOOD)
    c.rect(53, 32, 4, 4, GLASS.mid)
    c.set(56, 39, GREY_LIGHT)
    c.outline()


def _bed(c, style, row):
    duvet = ramp_for(row["palette"])
    c.slab(4, 28, 3, 16, WOOD)  # headboard
    c.rect(7, 38, 22, 3, WOOD.mid)  # frame
    c.rect(5, 41, 2, 3, WOOD.dark)
    c.rect(26, 41, 2, 3, WOOD.dark)
    c.slab(7, 33, 20, 5, duvet)
    c.sphere(8, 31, 7, 3, PORCELAIN)
    if style == 1:  # striped duvet
        for x in (12, 17, 22):
            c.rect(x, 34, 1, 4, duvet.light)
    elif style == 2:  # quilted squares
        for x in range(9, 26, 4):
            c.rect(x, 35, 2, 2, duvet.light)
    elif style == 3:  # duvet turned down, with a sheet line
        c.rect(7, 33, 20, 1, PORCELAIN.mid)
    c.outline()


def _decor_home(c, style, row):
    tint = ramp_for(row["palette"])
    if style == 0:  # landscape in a frame
        c.slab(36, 8, 14, 9, WOOD)
        c.rect(38, 10, 10, 5, ramp(5).mid)
        c.rect(38, 13, 10, 2, ramp(3).mid)
    elif style == 1:  # shelf with books
        c.rect(34, 15, 24, 1, WOOD.mid)
        for i, x in enumerate(range(35, 56, 3)):
            c.rect(x, 11 + i % 2, 2, 4 - i % 2, ramp(i * 2 % 8).mid)
    elif style == 2:  # wall mirror: a framed rectangle with pale reflective glass
        c.slab(44, 8, 8, 10, FRAME)
        c.rect(45, 9, 6, 8, GLASS.highlight)
        c.rect(45, 9, 6, 1, WHITE)
        c.set(46, 11, WHITE)
        c.set(47, 12, WHITE)
        c.rect(45, 15, 6, 2, GLASS.light)
    elif style == 3:  # round wall clock
        c.sphere(47, 8, 10, 10, PORCELAIN)
        c.rect(51, 10, 1, 3, GREY_DARK)
    else:  # pennant bunting
        for x in range(35, 59):
            c.set(x, 9 + (x % 4 == 0), tint.mid)
        for x in (38, 45, 52):
            c.rect(x, 11, 2, 3, tint.light)
    c.outline()


def _personal(c, style, row):
    tint = ramp_for(row["palette"])
    if style == 0:  # teddy bear
        c.sphere(44, 25, 6, 6, WOOD)
        c.sphere(42, 29, 10, 6, WOOD)
        c.set(45, 27, GREY_DARK)
    elif style == 1:  # small potted plant
        c.slab(47, 29, 5, 3, ramp(0))
        c.sphere(45, 25, 8, 5, tint)
    elif style == 2:  # stack of books
        c.slab(41, 29, 12, 2, ramp(4))
        c.slab(43, 27, 10, 2, ramp(1))
        c.slab(42, 25, 11, 2, ramp(6))
    elif style == 3:  # bedside lamp
        c.slab(45, 22, 6, 3, tint)
        c.rect(47, 25, 1, 4, GREY_DARK)
        c.rect(44, 29, 7, 2, GREY_DARK)
    else:  # slippers
        c.slab(41, 29, 5, 3, tint)
        c.slab(48, 29, 5, 3, tint)
    c.outline()


def paint_office(c, slot, row):
    style = row["style"]
    if slot == "signage":
        _window(c, style, row)
    elif slot == "decor":
        _decor_office(c, style, row)
    elif slot == "desk_bay":
        _desk_bay(c, style, row)
    else:
        raise ValueError("office has no slot %r" % slot)
    return c


def paint_home(c, slot, row):
    style = row["style"]
    if slot == "bed":
        _bed(c, style, row)
    elif slot == "decor":
        _decor_home(c, style, row)
    elif slot == "personal":
        _personal(c, style, row)
    else:
        raise ValueError("home has no slot %r" % slot)
    return c
