"""Shopfront painters: awning, sign, goods (the window display), counter and lighting.

A shopfront is 64 by 48 (four cells wide, three tall). Layers draw in the template's
slot order: awning, sign, goods, counter, lighting. The counter layer carries the wall,
the window frame, the door and the counter, and leaves the window open so the goods
layer shows through.

Each shop type has its own identity colour (a hue family, used for its sign and counter
trim) and its own goods (see shop_goods.py). Unknown shop ids fall back to a
deterministic family and crates, so a new shop in data/shops never breaks the build.
"""
from collections import namedtuple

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


def _awning(c, style, row, look):
    """Stripes in the shop's colour, alternating with the swap's accent (cream if it matches)."""
    shop = look_ramp(look)
    accent = ramp_for(row["palette"])
    if accent.mid // 8 == shop.mid // 8:
        accent = CREAM
    for x in range(64):
        colour = shop.mid if (x // 8) % 2 == 0 else accent.mid
        c.rect(x, 0, 1, 9, colour)
    c.rect(0, 0, 64, 1, shop.light)
    for x in range(64):
        if x % 8 in (1, 2, 3, 4, 5, 6):
            colour = shop.mid if (x // 8) % 2 == 0 else accent.mid
            c.set(x, 9, colour)
            c.set(x, 10, colour)
            if x % 8 in (2, 3, 4, 5):
                c.set(x, 11, shop.shade)
    c.outline()


def look_ramp(look):
    return ramp(look.family)


def _sign(c, style, look):
    board = look_ramp(look)
    if style == 0:  # fascia board with block lettering
        c.slab(12, 14, 40, 8, board)
        c.rect(16, 17, 4, 2, CREAM.mid)
        c.rect(22, 17, 4, 2, CREAM.mid)
        c.rect(28, 17, 4, 2, CREAM.mid)
        c.rect(34, 17, 8, 2, CREAM.mid)
        c.rect(44, 17, 4, 2, CREAM.mid)
    elif style == 1:  # hanging board on two chains
        c.rect(18, 12, 1, 3, GREY_LIGHT)
        c.rect(45, 12, 1, 3, GREY_LIGHT)
        c.slab(15, 15, 34, 6, board)
        c.rect(20, 17, 6, 1, CREAM.mid)
        c.rect(30, 17, 4, 1, CREAM.mid)
        c.rect(38, 17, 6, 1, CREAM.mid)
    else:  # oval badge
        c.sphere(18, 12, 28, 10, board)
        c.rect(24, 16, 16, 2, CREAM.mid)
    c.outline()


def _lighting(c, style):
    if style == 0:  # warm lamps under the awning
        for x in (8, 24, 40, 56):
            c.rect(x, 12, 3, 1, LAMP)
            c.set(x + 1, 13, LAMP)
    else:  # string of bulbs
        c.rect(0, 12, 64, 1, GREY_DARK)
        for x in range(3, 62, 6):
            c.set(x, 13, LAMP)
            c.set(x + 1, 13, ramp(0).light)


def _counter(c, look):
    c.slab(0, 22, 4, 26, WALL)  # wall pillars either side of the window
    c.slab(60, 22, 4, 26, WALL)
    c.rect(4, 22, 56, 2, WALL.mid)
    c.rect(3, 24, 38, 1, WOOD.mid)  # window frame
    c.rect(3, 25, 1, 13, WOOD.mid)
    c.rect(41, 24, 1, 14, WOOD.mid)
    c.rect(42, 22, 1, 16, WALL.mid)
    c.slab(0, 38, 64, 10, WOOD)  # counter
    c.rect(0, 38, 64, 2, look_ramp(look).mid)
    for x in range(8, 64, 16):
        c.rect(x, 42, 1, 6, WOOD.shade)
    c.slab(43, 24, 14, 24, WOOD)  # door
    c.rect(45, 26, 10, 9, GLASS.mid)
    c.rect(45, 26, 10, 1, GLASS.highlight)
    c.set(53, 37, GREY_LIGHT)
    c.outline(skip=lambda x, y: 4 <= x <= 40 and 25 <= y <= 37)  # keep the window open


def paint(c, slot, row):
    look = look_for(row.get("shop", ""))
    style = row["style"]
    if slot == "awning":
        _awning(c, style, row, look)
    elif slot == "sign":
        _sign(c, style, look)
    elif slot == "goods":
        shop_goods.paint(c, look.goods, style, look_ramp(look))
    elif slot == "counter":
        _counter(c, look)
    elif slot == "lighting":
        _lighting(c, style)
    else:
        raise ValueError("shop has no slot %r" % slot)
    return c
