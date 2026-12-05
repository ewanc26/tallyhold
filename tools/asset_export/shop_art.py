"""Shopfront painters: awning, sign, goods (the window display), counter and lighting.

A shopfront is 64 by 48 (four cells wide, three tall). A variation may declare a narrower
frontage (2 or 3 cells, see shop_front.py): it is drawn from the left edge, and every layer
stops at the frontage edge, so the rest of the canvas stays transparent. Layers draw in the
template's slot order: awning, sign, goods, counter, lighting. The counter layer carries the
wall, the window frame, the door and the counter, and leaves the window open so the goods
layer shows through.

Each shop type has its own identity colour (a hue family, used for its sign and counter
trim) and its own goods (see shop_goods.py). Unknown shop ids fall back to a
deterministic family and crates, so a new shop in data/shops never breaks the build.
"""
from collections import namedtuple

import shop_front
import shop_goods
from shading import GLASS, GREY_DARK, GREY_LIGHT, WOOD, neutral, ramp, ramp_for

ShopLook = namedtuple("ShopLook", "family goods")

# Identity colour per shop type. Families are distinct, so the signs read apart.
LOOKS = {
    "bakery": ShopLook(0, "bakery"),
    "bookshop": ShopLook(4, "bookshop"),
    "cafe": ShopLook(1, "cafe"),
    "clothing": ShopLook(6, "clothing"),
    "electronics": ShopLook(5, "electronics"),
    "florist": ShopLook(7, "florist"),
    "pharmacy": ShopLook(3, "pharmacy"),
}

CREAM = neutral(15, 14, 12)  # awning stripes and sign lettering
WALL = neutral(15, 14, 12)
LAMP = ramp(1).highlight


def look_for(shop_id):
    if shop_id in LOOKS:
        return LOOKS[shop_id]
    return ShopLook(sum(ord(ch) for ch in shop_id) % 8, "crates")


def _awning(c, front, row, look):
    """Stripes in the shop's colour, alternating with the swap's accent (cream if it matches)."""
    shop = look_ramp(look)
    accent = ramp_for(row["palette"])
    if accent.mid // 8 == shop.mid // 8:
        accent = CREAM
    for x in range(front.w):
        colour = shop.mid if (x // 8) % 2 == 0 else accent.mid
        c.rect(x, 0, 1, 9, colour)
    c.rect(0, 0, front.w, 1, shop.light)
    for x in range(front.w):
        if x % 8 in (1, 2, 3, 4, 5, 6):
            colour = shop.mid if (x // 8) % 2 == 0 else accent.mid
            c.set(x, 9, colour)
            c.set(x, 10, colour)
            if x % 8 in (2, 3, 4, 5):
                c.set(x, 11, shop.shade)
    c.outline(skip=_past(front))


def look_ramp(look):
    return ramp(look.family)


def _past(front):
    """Outline skip: nothing is outlined beyond the frontage edge."""
    return lambda x, y: x >= front.w


def _sign(c, style, look, front):
    """The sign board, centred on the frontage. Offsets are designed for a 40 pixel board
    (shop_front.scaled), so a narrower board keeps the same lettering."""
    board = look_ramp(look)
    x0, sw = front.sign_x, front.sign_w

    def at(offset):
        return x0 + shop_front.scaled(offset, sw)

    def size(width):
        return shop_front.scaled(width, sw)

    if style == 0:  # fascia board with block lettering
        c.slab(x0, 14, sw, 8, board)
        for offset, width in ((4, 4), (10, 4), (16, 4), (22, 8), (32, 4)):
            c.rect(at(offset), 17, size(width), 2, CREAM.mid)
    elif style == 1:  # hanging board on two chains
        c.rect(x0 + 6, 12, 1, 3, GREY_LIGHT)
        c.rect(x0 + sw - 7, 12, 1, 3, GREY_LIGHT)
        c.slab(x0 + 3, 15, sw - 6, 6, board)
        for offset, width in ((8, 6), (18, 4), (26, 6)):
            c.rect(at(offset), 17, size(width), 1, CREAM.mid)
    else:  # oval badge
        c.sphere(x0 + 6, 12, sw - 12, 10, board)
        c.rect(at(12), 16, size(16), 2, CREAM.mid)
    c.outline(skip=_past(front))


def _lighting(c, style, front):
    if style == 0:  # warm lamps under the awning, one every two cells
        for x in range(8, front.w, 16):
            c.rect(x, 12, 3, 1, LAMP)
            c.set(x + 1, 13, LAMP)
    else:  # string of bulbs
        c.rect(0, 12, front.w, 1, GREY_DARK)
        for x in range(3, front.w - 2, 6):
            c.set(x, 13, LAMP)
            c.set(x + 1, 13, ramp(0).light)


def _counter(c, look, front):
    w, gx, gw, dx, dw = front.w, front.glass_x, front.glass_w, front.door_x, front.door_w
    c.slab(0, 22, 4, 26, WALL)  # wall pillars either side of the window
    c.slab(w - 4, 22, 4, 26, WALL)
    c.rect(4, 22, w - 8, 2, WALL.mid)
    c.rect(gx - 1, 24, gw + 2, 1, WOOD.mid)  # window frame
    c.rect(gx - 1, 25, 1, 13, WOOD.mid)
    c.rect(gx + gw + 1, 24, 1, 14, WOOD.mid)
    c.rect(dx - 1, 22, 1, 16, WALL.mid)
    c.slab(0, 38, w, 10, WOOD)  # counter
    c.rect(0, 38, w, 2, look_ramp(look).mid)
    for x in range(8, w, 16):
        c.rect(x, 42, 1, 6, WOOD.shade)
    c.slab(dx, 24, dw, 24, WOOD)  # door
    c.rect(dx + 2, 26, dw - 4, 9, GLASS.mid)
    c.rect(dx + 2, 26, dw - 4, 1, GLASS.highlight)
    c.set(dx + 10, 37, GREY_LIGHT)
    # keep the window open, and stay inside the frontage
    c.outline(skip=lambda x, y: x >= w or (gx <= x <= gx + gw and 25 <= y <= 37))


def paint(c, slot, row):
    look = look_for(row.get("shop", ""))
    style = row["style"]
    front = shop_front.front_for(row)
    if slot == "awning":
        _awning(c, front, row, look)
    elif slot == "sign":
        _sign(c, style, look, front)
    elif slot == "goods":
        shop_goods.paint(c, look.goods, style, look_ramp(look), front)
    elif slot == "counter":
        _counter(c, look, front)
    elif slot == "lighting":
        _lighting(c, style, front)
    else:
        raise ValueError("shop has no slot %r" % slot)
    return c
