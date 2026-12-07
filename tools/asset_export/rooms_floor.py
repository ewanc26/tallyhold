"""Interior spreads: the floor backgrounds and the lobby's furnishings, drawn as 96 by 48 tiles.

Every spread reads as indoors: a ceiling with lights along the top, walls with skirting, and a floor. Furniture is
drawn by the furniture and room painters at the same 64 by 48 scale, then stamped onto the tile, so the objects keep
their own outlines. The tile repeats across the floor, so each pattern divides 96 evenly and every pixel is painted.
Floor styles: 0 home (wallpaper, bed and rug), 1 office (glass partitions, a desk bay and carpet), 2 shop (shelves
of goods, a counter and a chequered floor), 3 park (a glass roof, a hedge, a fountain and tiled paths).
"""
import amenity_art
import furniture_art
import rooms_interior
from pixels import Canvas
from shading import GLASS, GREY_DARK, GREY_LIGHT, GREY_MID, WOOD, neutral, ramp, ramp_for

FRAME = neutral(GREY_LIGHT, GREY_MID, GREY_DARK)
STONE = neutral(GREY_LIGHT, GREY_MID, GREY_DARK)
CEILING = neutral(GREY_MID, GREY_DARK, GREY_DARK)
LAMP = ramp(1).highlight
LAMP_GLOW = ramp(1).light
GRASS = ramp(3)  # green: the park's hedge, plants and grass keep their hue whatever the swap
SKY = ramp(5)


def ceiling(c):
    """The top three rows: a ceiling with a cornice shadow and a light every 24 pixels."""
    c.rect(0, 0, 96, 3, CEILING.mid)
    c.rect(0, 3, 96, 1, CEILING.dark)
    for x in range(6, 96, 24):
        c.rect(x, 1, 6, 1, LAMP)
        c.rect(x + 1, 2, 4, 1, LAMP_GLOW)


def piece(paint, slot, style, palette):
    """One furniture or room piece on its own 64 by 48 canvas, drawn by the painter it belongs to."""
    c = Canvas(64, 48)
    paint(c, slot, {"slot": slot, "style": style, "palette": palette})
    return c


def stamp(c, src, dx, dy):
    """Copies every drawn cell of a piece onto the tile, shifted by (dx, dy). Cells outside the tile are dropped."""
    for y in range(src.height):
        for x in range(src.width):
            colour = src.get(x, y)
            if colour is not None:
                c.set(x + dx, y + dy, colour)


def _home(c, row):
    tint = ramp_for(row["palette"])
    c.rect(0, 4, 96, 28, tint.light)
    for x in range(0, 96, 12):  # wallpaper stripes
        c.rect(x, 4, 2, 28, tint.mid)
    c.rect(0, 32, 96, 3, tint.shade)  # skirting
    c.rect(0, 35, 96, 1, WOOD.light)
    c.rect(0, 36, 96, 12, WOOD.mid)
    for y in (38, 42, 46):  # plank seams
        c.rect(0, y, 96, 1, WOOD.shade)
    for band, y in enumerate((36, 40, 44)):  # staggered end joints
        for x in range(8 + (band % 2) * 8, 96, 16):
            c.rect(x, y, 1, 4, WOOD.shade)
    c.rect(28, 40, 24, 6, tint.mid)  # rug
    c.rect(28, 40, 24, 1, tint.light)
    palette = row["palette"]
    stamp(c, piece(rooms_interior.paint_home, "decor", 0, palette), 0, 0)
    stamp(c, piece(rooms_interior.paint_home, "bed", 0, palette), 2, 0)
    stamp(c, piece(rooms_interior.paint_home, "personal", 0, palette), 36, 10)
    stamp(c, piece(furniture_art.paint, "plant", 0, palette), 80, 30)


def _office(c, row):
    tint = ramp_for(row["palette"])
    c.rect(0, 4, 96, 28, FRAME.light)
    for x in range(0, 96, 24):  # glass partitions: frosted panes between mullions
        c.rect(x, 4, 1, 28, FRAME.mid)
        c.rect(x + 1, 5, 22, 26, GLASS.mid)
        c.rect(x + 1, 5, 22, 1, GLASS.light)
    c.rect(0, 32, 96, 3, FRAME.mid)  # skirting
    c.rect(0, 35, 96, 13, STONE.mid)  # carpet
    for y in range(36, 48, 4):
        for x in range(0, 96, 4):
            c.set(x + ((y // 4) % 2) * 2, y, STONE.light)
    c.rect(0, 35, 96, 1, tint.mid)
    palette = row["palette"]
    stamp(c, piece(rooms_interior.paint_office, "desk_bay", 0, palette), 2, 0)
    stamp(c, piece(rooms_interior.paint_office, "decor", 0, palette), 46, 0)
    stamp(c, piece(furniture_art.paint, "plant", 0, palette), 76, 30)


def _shop(c, row):
    tint = ramp_for(row["palette"])
    c.rect(0, 4, 96, 28, WOOD.light)  # boards
    for y in (12, 20, 28):  # shelves of goods
        c.rect(0, y, 96, 1, WOOD.shade)
        for x in range(1, 96, 4):
            colour = (tint.mid, tint.light, WOOD.mid, GLASS.mid)[(x // 4 + y) % 4]
            c.rect(x, y - 3, 3, 3, colour)
    c.rect(28, 5, 40, 4, tint.dark)  # sign
    c.rect(30, 6, 36, 2, tint.light)
    c.rect(0, 32, 96, 3, WOOD.shade)  # skirting
    for y in range(35, 48, 6):  # chequered floor
        for x in range(0, 96, 6):
            c.rect(x, y, 6, 6, STONE.light if ((x // 6) + (y - 35) // 6) % 2 == 0 else STONE.mid)
    c.rect(36, 36, 36, 3, WOOD.light)  # counter
    c.rect(36, 39, 36, 9, WOOD.shade)
    c.rect(38, 41, 32, 1, WOOD.mid)
    palette = row["palette"]
    stamp(c, piece(furniture_art.paint, "plant", 2, palette), 4, 30)


def _park(c, row):
    c.rect(0, 0, 96, 3, SKY.light)  # glass roof: pale panes in dark bars
    for x in range(0, 96, 16):
        c.rect(x, 0, 1, 3, FRAME.mid)
    c.rect(0, 3, 96, 29, STONE.light)  # wall
    c.rect(0, 20, 96, 12, GRASS.mid)  # hedge
    for x in range(4, 96, 8):
        c.set(x, 21 + (x // 8) % 3, GRASS.light)
    c.rect(0, 32, 96, 3, GRASS.dark)
    c.rect(0, 35, 96, 13, STONE.mid)  # tiled path
    for x in range(0, 96, 12):
        c.rect(x, 35, 1, 13, STONE.light)
    for y in (41,):
        c.rect(0, y, 96, 1, STONE.light)
    palette = row["palette"]
    # The fountain is not painted here: FloorRoom plays its animated clip over the bare tile at FOUNTAIN_X.
    stamp(c, piece(furniture_art.paint, "plant", 4, palette), 2, 30)
    stamp(c, piece(furniture_art.paint, "plant", 2, palette), 78, 30)


STYLES = (_home, _office, _shop, _park)


def paint(c, slot, row):
    """The floor spread for a floor kind: one 96 by 48 tile per style and swap."""
    if slot != "floor":
        raise ValueError("floor backgrounds have no slot %r" % slot)
    ceiling(c)
    STYLES[row["style"]](c, row)
    return c


def lobby_furniture(c, row):
    """The lobby's reception desk, lounge fixture and plants: objects, so they are outlined.

    Drawn as its own layer over the background, so the background tile stays outline-free. The shaft and car are
    drawn over columns 60 to 80, so the furniture stays on either side of them.
    """
    tint = ramp_for(row["palette"])
    c.slab(6, 30, 30, 5, WOOD)  # reception desk
    c.rect(7, 35, 2, 9, WOOD.dark)
    c.rect(31, 35, 2, 9, WOOD.dark)
    c.rect(6, 29, 30, 1, tint.mid)
    stamp(c, piece(amenity_art.amenity, "lounge_fixture", 0, row["palette"]), 0, 0)
    stamp(c, piece(furniture_art.paint, "plant", 0, row["palette"]), 84, 30)
