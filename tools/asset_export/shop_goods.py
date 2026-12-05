"""Window goods for each shop type. Each shop type has its own shapes: cups and cake, loaves,
shirts on a rail, monitors, bottles, book spines, bouquets. Style picks the arrangement.

Goods sit on the shelf (row 31) inside the window glass (x 4 to 39, rows 25 to 36).
Everything stands on row 30 or above. Colours come from master palette ramps.
"""
from shading import GLASS, GREY_DARK, GREY_LIGHT, GREY_MID, WOOD, neutral, ramp

PORCELAIN = neutral(67, 68, 69)


def _shelf(c):
    c.rect(5, 31, 35, 1, WOOD.mid)
    c.rect(5, 32, 35, 1, WOOD.shade)


def _cafe(c, style, ident):
    for i in range(4):
        x = 6 + i * 8
        if style == 0:  # cups and saucers
            c.rect(x, 27, 4, 3, PORCELAIN.mid)
            c.rect(x, 27, 4, 1, WOOD.mid)
            c.set(x + 4, 28, GREY_LIGHT)
            c.rect(x - 1, 30, 6, 1, PORCELAIN.light)
        else:  # cake slices with icing and a cherry
            c.rect(x, 28, 6, 2, ramp(7).mid)
            c.rect(x, 28, 6, 1, ramp(7).light)
            c.rect(x, 30, 6, 1, ramp(1).mid)
            c.set(x + 2, 27, ramp(0).mid)


def _bakery(c, style, ident):
    for i in range(4):
        x = 5 + i * 8
        if style == 0:  # round loaves with a score line
            c.sphere(x, 26, 7, 5, ramp(1))
            c.set(x + 2, 27, WOOD.light)
        else:  # croissants: short fat arcs
            c.rect(x, 28, 6, 2, ramp(1).mid)
            c.rect(x, 28, 1, 2, ramp(1).shade)
            c.rect(x + 5, 28, 1, 2, ramp(1).shade)
            c.set(x + 2, 28, ramp(1).light)


def _clothing(c, style, ident):
    c.rect(5, 26, 35, 1, GREY_MID)
    for i in range(4):
        x = 7 + i * 8
        colour = ramp(ident.mid // 8 + i * 2)
        if style == 0:  # shirts hung on the rail
            c.set(x + 2, 25, GREY_DARK)
            c.slab(x, 27, 5, 4, colour)
            c.rect(x - 1, 27, 1, 2, colour.mid)
            c.rect(x + 5, 27, 1, 2, colour.mid)
        else:  # stacked jumpers
            c.slab(x, 28, 6, 3, colour)


def _electronics(c, style, ident):
    for i in range(3):
        x = 5 + i * 11
        if style == 0:  # monitors on stands
            c.rect(x, 25, 9, 6, GREY_DARK)
            c.rect(x + 1, 26, 7, 4, GLASS.mid)
            c.set(x + 1, 26, GLASS.highlight)
        else:  # phones standing up
            c.rect(x + 2, 26, 4, 5, GREY_DARK)
            c.rect(x + 3, 27, 2, 3, GLASS.mid)


def _pharmacy(c, style, ident):
    c.rect(7, 25, 1, 3, ident.mid)  # green cross in the window corner
    c.rect(6, 26, 3, 1, ident.mid)
    for i in range(4):
        x = 12 + i * 6
        if style == 0:  # bottles with coloured caps and white labels
            c.rect(x, 27, 3, 4, PORCELAIN.light)
            c.rect(x, 26, 3, 1, ident.shade)
            c.set(x + 1, 28, ident.mid)
        else:  # boxed medicines with a cross
            c.slab(x - 1, 27, 5, 4, PORCELAIN)
            c.set(x + 1, 28, ident.mid)
            c.set(x + 1, 29, ident.mid)


def _bookshop(c, style, ident):
    if style == 0:  # spines of different colours, standing
        for i in range(12):
            x = 5 + i * 3
            c.rect(x, 26 + i % 2, 2, 5 - i % 2, ramp((i * 3 + 1) % 8).mid)
            c.set(x, 26 + i % 2, ramp((i * 3 + 1) % 8).light)
    else:  # flat stacks
        c.slab(6, 28, 14, 2, ramp(0))
        c.slab(8, 26, 12, 2, ramp(4))
        c.slab(22, 27, 12, 3, ramp(5))


def _florist(c, style, ident):
    for i in range(4):
        x = 6 + i * 8
        c.rect(x + 1, 29, 1, 2, ramp(3).mid)  # stems
        c.rect(x, 26, 6, 3, ramp(6).mid)
        c.rect(x, 26, 6, 1, ramp(6).light)
        c.sphere(x - 1, 24, 4, 4, ramp(7))
        c.set(x + 2, 25, ramp(1).light)
        if style == 1:  # wrapped bouquet, a paper cone
            c.rect(x + 3, 28, 3, 2, PORCELAIN.mid)


def _crates(c, style, ident):
    for i in range(3):
        x = 6 + i * 11
        c.slab(x, 27, 9, 4, WOOD)
        c.rect(x, 29, 9, 1, WOOD.shade)


GOODS = {
    "cafe": _cafe,
    "bakery": _bakery,
    "clothing": _clothing,
    "electronics": _electronics,
    "pharmacy": _pharmacy,
    "bookshop": _bookshop,
    "florist": _florist,
    "crates": _crates,
}


def paint(c, kind, style, ident):
    """Draw the window glass, shelf and goods of one shop type."""
    c.slab(4, 25, 36, 12, GLASS)
    _shelf(c)
    GOODS[kind](c, style, ident)
    c.outline()
