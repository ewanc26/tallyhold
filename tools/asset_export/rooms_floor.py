"""Floor backgrounds: one full-width spread per kind of floor, drawn as a 96 by 48 tile in the lobby template.

The game repeats the tile across the whole floor, so every edge is periodic: each pattern divides 96 evenly, and
nothing is cut at the tile's left or right edge. The wall fills the top 36 rows and the floor the bottom 12. Every
pixel is painted, so a floor is never see-through. Styles: 0 home (wallpaper and wood), 1 office (windows and
carpet), 2 shop (striped awning and a tiled floor), 3 park (sky, bushes and grass). The palette sets the accent hue.
"""
from shading import GLASS, GREY_DARK, GREY_LIGHT, GREY_MID, WHITE, WOOD, neutral, ramp, ramp_for

FRAME = neutral(GREY_LIGHT, GREY_MID, GREY_DARK)
STONE = neutral(GREY_LIGHT, GREY_MID, GREY_DARK)
GRASS = ramp(3)  # green: the park's grass, bushes and hedge keep their hue whatever the swap
SKY = ramp(5)


def _home(c, tint):
    c.rect(0, 0, 96, 36, tint.light)
    for x in range(0, 96, 12):  # wallpaper stripes
        c.rect(x, 0, 2, 36, tint.mid)
    c.rect(0, 32, 96, 3, tint.shade)  # skirting
    c.rect(0, 35, 96, 1, WOOD.light)
    c.rect(0, 36, 96, 12, WOOD.mid)
    for y in (38, 42, 46):  # plank seams
        c.rect(0, y, 96, 1, WOOD.shade)
    for band, y in enumerate((36, 40, 44)):  # staggered end joints
        for x in range(8 + (band % 2) * 8, 96, 16):
            c.rect(x, y, 1, 4, WOOD.shade)


def _office(c, tint):
    c.rect(0, 0, 96, 36, FRAME.mid)
    for x in range(0, 96, 24):  # a window every 24 pixels
        c.rect(x + 4, 6, 16, 14, FRAME.mid)
        c.rect(x + 5, 7, 14, 12, GLASS.mid)
        c.rect(x + 5, 7, 14, 1, GLASS.highlight)
        c.rect(x + 11, 7, 2, 12, FRAME.mid)
    c.rect(0, 32, 96, 4, tint.mid)  # desk-height rail
    c.rect(0, 36, 96, 12, STONE.mid)  # carpet, grey so the swap's hue stays on the rail
    for y in range(37, 48, 4):  # carpet pile
        for x in range(0, 96, 4):
            c.set(x + ((y // 4) % 2) * 2, y, STONE.light)


def _shop(c, tint):
    for x in range(0, 96, 8):  # striped awning
        c.rect(x, 0, 4, 8, tint.mid)
        c.rect(x + 4, 0, 4, 8, tint.light)
    c.rect(0, 8, 96, 1, tint.dark)
    c.rect(0, 9, 96, 27, WOOD.light)  # shop wall in boards
    for y in range(15, 36, 6):
        c.rect(0, y, 96, 1, WOOD.shade)
    for y in range(36, 48, 6):  # chequered floor
        for x in range(0, 96, 6):
            c.rect(x, y, 6, 6, STONE.light if ((x // 6) + (y - 36) // 6) % 2 == 0 else STONE.mid)


def _park(c, tint):
    c.rect(0, 0, 96, 22, SKY.light)  # sky
    for x in (8, 40, 72):  # clouds every 32 pixels
        c.rect(x, 5, 8, 2, WHITE)
    for x in (16, 48, 80):  # bushes every 32 pixels
        c.disc(x - 8, 12, 16, 12, GRASS.mid)
        c.disc(x - 6, 13, 10, 6, GRASS.light)
    c.rect(0, 22, 96, 12, GRASS.dark)  # hedge line
    c.rect(0, 34, 96, 2, STONE.light)  # path edge
    c.rect(0, 36, 96, 12, GRASS.mid)  # grass
    for x in range(3, 96, 8):  # tufts
        c.set(x, 37 + (x // 8) % 3, GRASS.light)


STYLES = (_home, _office, _shop, _park)


def paint(c, slot, row):
    if slot != "floor":
        raise ValueError("floor backgrounds have no slot %r" % slot)
    STYLES[row["style"]](c, ramp_for(row["palette"]))
    return c
