"""Window goods for each shop type. Each shop type has its own shapes: cups and cake, loaves,
shirts on a rail, monitors, bottles, book spines, bouquets. Style picks the arrangement.

Goods sit on the shelf inside the window glass (rows 25 to 36). Everything stands on row 30
or above. Colours come from master palette ramps. The glass is front.glass_w wide, starting
at front.glass_x: each shop type fits as many of its goods as the glass holds (at most its
original count, so a 4 cell window keeps the original arrangement), and goods never leave
the glass.
"""
from shading import GLASS, GREY_DARK, GREY_LIGHT, GREY_MID, WOOD, neutral, ramp

PORCELAIN = neutral(67, 68, 69)


def _items(gx, gw, anchor, extent, step, most):
    """Anchor x of each item, left to right: as many as fit in the glass, at most `most`.
    anchor is the offset from the glass edge; extent is how far one item reaches from it."""
    count = max(1, min(most, (gw - anchor - extent) // step + 1))
    return [gx + anchor + i * step for i in range(count)]


def _shelf(c, gx, gw):
    c.rect(gx + 1, 31, gw - 1, 1, WOOD.mid)
    c.rect(gx + 1, 32, gw - 1, 1, WOOD.shade)


def _cafe(c, style, ident, gx, gw):
    for x in _items(gx, gw, 2, 6, 8, 4):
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


def _bakery(c, style, ident, gx, gw):
    for x in _items(gx, gw, 1, 7, 8, 4):
        if style == 0:  # round loaves with a score line
            c.sphere(x, 26, 7, 5, ramp(1))
            c.set(x + 2, 27, WOOD.light)
        else:  # croissants: short fat arcs
            c.rect(x, 28, 6, 2, ramp(1).mid)
            c.rect(x, 28, 1, 2, ramp(1).shade)
            c.rect(x + 5, 28, 1, 2, ramp(1).shade)
            c.set(x + 2, 28, ramp(1).light)


def _clothing(c, style, ident, gx, gw):
    xs = _items(gx, gw, 3, 6, 8, 4)
    c.rect(gx + 1, 26, gw - 1, 1, GREY_MID)
    for i, x in enumerate(xs):
        colour = ramp(ident.mid // 8 + i * 2)
        if style == 0:  # shirts hung on the rail
            c.set(x + 2, 25, GREY_DARK)
            c.slab(x, 27, 5, 4, colour)
            c.rect(x - 1, 27, 1, 2, colour.mid)
            c.rect(x + 5, 27, 1, 2, colour.mid)
        else:  # stacked jumpers
            c.slab(x, 28, 6, 3, colour)


def _electronics(c, style, ident, gx, gw):
    phones = style == 1 or gw < 14  # too narrow for a monitor: stand phones up
    if phones:
        for x in _items(gx, gw, 3, 4, 11, 3):
            c.rect(x, 26, 4, 5, GREY_DARK)
            c.rect(x + 1, 27, 2, 3, GLASS.mid)
    else:
        for x in _items(gx, gw, 1, 9, 11, 3):  # monitors on stands
            c.rect(x, 25, 9, 6, GREY_DARK)
            c.rect(x + 1, 26, 7, 4, GLASS.mid)
            c.set(x + 1, 26, GLASS.highlight)


def _pharmacy(c, style, ident, gx, gw):
    c.rect(gx + 3, 25, 1, 3, ident.mid)  # green cross in the window corner
    c.rect(gx + 2, 26, 3, 1, ident.mid)
    for x in _items(gx, gw, 8, 4, 6, 4):
        if style == 0:  # bottles with coloured caps and white labels
            c.rect(x, 27, 3, 4, PORCELAIN.light)
            c.rect(x, 26, 3, 1, ident.shade)
            c.set(x + 1, 28, ident.mid)
        else:  # boxed medicines with a cross
            c.slab(x - 1, 27, 5, 4, PORCELAIN)
            c.set(x + 1, 28, ident.mid)
            c.set(x + 1, 29, ident.mid)


def _bookshop(c, style, ident, gx, gw):
    if style == 0:  # spines of different colours, standing
        for i, x in enumerate(_items(gx, gw, 1, 2, 3, 12)):
            c.rect(x, 26 + i % 2, 2, 5 - i % 2, ramp((i * 3 + 1) % 8).mid)
            c.set(x, 26 + i % 2, ramp((i * 3 + 1) % 8).light)
    else:  # flat stacks
        c.slab(gx + 2, 28, min(14, gw - 2), 2, ramp(0))
        c.slab(gx + 4, 26, min(12, gw - 4), 2, ramp(4))
        c.slab(gx + 18, 27, min(12, gw - 18), 3, ramp(5))


def _florist(c, style, ident, gx, gw):
    for x in _items(gx, gw, 2, 6, 8, 4):
        c.rect(x + 1, 29, 1, 2, ramp(3).mid)  # stems
        c.rect(x, 26, 6, 3, ramp(6).mid)
        c.rect(x, 26, 6, 1, ramp(6).light)
        c.sphere(x - 1, 24, 4, 4, ramp(7))
        c.set(x + 2, 25, ramp(1).light)
        if style == 1:  # wrapped bouquet, a paper cone
            c.rect(x + 3, 28, 3, 2, PORCELAIN.mid)


def _crates(c, style, ident, gx, gw):
    for x in _items(gx, gw, 2, 9, 11, 3):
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


def paint(c, kind, style, ident, front):
    """Draw the window glass, shelf and goods of one shop type."""
    gx, gw = front.glass_x, front.glass_w
    c.slab(gx, 25, gw, 12, GLASS)
    _shelf(c, gx, gw)
    GOODS[kind](c, style, ident, gx, gw)
    c.outline(skip=lambda x, y: x >= front.w)
