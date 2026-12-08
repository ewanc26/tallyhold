"""Draws the interface art: nine-slice frames, a focus ring and the menu backdrop.

The frames are deliberately small. Godot stretches their centre and edge bands,
so a 24 or 32 pixel tile covers every panel and button size the game needs.
All colours are indices into the shared master palette.
"""

import json

import png

GOLD_DARK = 9
GOLD = 11
GOLD_LIGHT = 13
GOLD_PALE = 15
NAVY_DEEP = 40
NAVY = 41
NAVY_LIGHT = 42
NAVY_PALE = 45
BLUE_PALE = 46
WHITE = 67
BLACK = 70

TRANSPARENT = None
_PALETTE = ()


def _canvas(width, height):
    return bytearray(width * height * 4)


def _put(pixels, width, x, y, colour, alpha=255):
    if colour is TRANSPARENT or not (0 <= x < width and 0 <= y < len(pixels) // (width * 4)):
        return
    value = _PALETTE[colour]
    offset = (y * width + x) * 4
    pixels[offset] = (value >> 16) & 255
    pixels[offset + 1] = (value >> 8) & 255
    pixels[offset + 2] = value & 255
    pixels[offset + 3] = alpha


def _fill(pixels, width, x0, y0, w, h, colour):
    for y in range(y0, y0 + h):
        for x in range(x0, x0 + w):
            _put(pixels, width, x, y, colour)


def _frame(size, fill, edge, light, dark, accent=None):
    """A chamfered nine-slice frame with a one pixel bevel."""
    pixels = _canvas(size, size)
    for y in range(size):
        for x in range(size):
            if x in (0, size - 1) and y in (0, size - 1):
                continue
            if x in (0, size - 1) or y in (0, size - 1):
                _put(pixels, size, x, y, edge)
            elif x == 1 or y == 1:
                _put(pixels, size, x, y, light)
            elif x == size - 2 or y == size - 2:
                _put(pixels, size, x, y, dark)
            else:
                _put(pixels, size, x, y, fill)
    if accent is not None:
        for x, y in ((2, 2), (size - 4, 2), (2, size - 4), (size - 4, size - 4)):
            _fill(pixels, size, x, y, 2, 2, accent)
    return pixels


def _panel():
    return _frame(32, NAVY_DEEP, NAVY_LIGHT, NAVY, NAVY_DEEP, GOLD_DARK)


def _button(fill, edge, light, dark):
    return _frame(24, fill, edge, light, dark)


def _focus():
    size = 24
    pixels = _canvas(size, size)
    for y in range(size):
        for x in range(size):
            if x in (0, size - 1) and y in (0, size - 1):
                continue
            if x in (0, size - 1) or y in (0, size - 1):
                _put(pixels, size, x, y, GOLD_LIGHT)
            elif x in (1, size - 2) or y in (1, size - 2):
                _put(pixels, size, x, y, GOLD_DARK)
    return pixels


def _backdrop():
    width, height = 320, 180
    pixels = _canvas(width, height)

    for y in range(150):
        band = NAVY_DEEP if y < 64 else NAVY
        _fill(pixels, width, 0, y, width, 1, band)
    for x in range(0, width, 2):
        _fill(pixels, width, x, 120, 1, 1, NAVY_LIGHT)

    stars = (
        (12, 12, WHITE), (28, 30, BLUE_PALE), (46, 9, WHITE), (63, 44, WHITE),
        (81, 20, BLUE_PALE), (96, 51, WHITE), (112, 14, WHITE), (128, 36, BLUE_PALE),
        (146, 8, WHITE), (168, 27, WHITE), (186, 49, BLUE_PALE), (203, 15, WHITE),
        (226, 36, WHITE), (241, 8, BLUE_PALE), (301, 22, WHITE), (312, 54, BLUE_PALE),
        (36, 64, BLUE_PALE), (105, 70, WHITE), (196, 66, WHITE), (282, 72, BLUE_PALE),
    )
    for x, y, colour in stars:
        _put(pixels, width, x, y, colour)
        if colour == WHITE:
            _put(pixels, width, x - 1, y, BLUE_PALE)
            _put(pixels, width, x + 1, y, BLUE_PALE)
            _put(pixels, width, x, y - 1, BLUE_PALE)
            _put(pixels, width, x, y + 1, BLUE_PALE)

    moon_x, moon_y, moon_r = 262, 42, 15
    for y in range(moon_y - moon_r, moon_y + moon_r + 1):
        for x in range(moon_x - moon_r, moon_x + moon_r + 1):
            if (x - moon_x) ** 2 + (y - moon_y) ** 2 <= moon_r ** 2:
                _put(pixels, width, x, y, GOLD_PALE)
    for x, y in ((257, 37), (266, 47), (268, 36), (255, 48)):
        _fill(pixels, width, x, y, 2, 2, BLUE_PALE)

    skyline = (
        (0, 130), (18, 112), (34, 124), (52, 96), (70, 118), (88, 104),
        (104, 128), (120, 88), (136, 108), (154, 76), (176, 100), (194, 90),
        (212, 116), (230, 102), (248, 122), (266, 110), (286, 128), (304, 114),
    )
    for index, (x, top) in enumerate(skyline):
        right = skyline[index + 1][0] if index + 1 < len(skyline) else width
        _fill(pixels, width, x, top, right - x, 150 - top, NAVY_DEEP)
        _fill(pixels, width, x, top, right - x, 1, NAVY_LIGHT)
        for wx in range(x + 5, right - 2, 9):
            for wy in range(top + 6, 146, 10):
                if (wx * 7 + wy * 3 + index) % 11 < 3:
                    _put(pixels, width, wx, wy, GOLD if (wx + wy) % 3 else GOLD_LIGHT)
                    _put(pixels, width, wx + 1, wy, GOLD_DARK)

    _fill(pixels, width, 146, 30, 30, 150, NAVY_DEEP)
    _fill(pixels, width, 146, 30, 1, 150, NAVY_LIGHT)
    _fill(pixels, width, 175, 30, 1, 150, NAVY_LIGHT)
    _fill(pixels, width, 150, 24, 22, 6, NAVY)
    _fill(pixels, width, 158, 14, 6, 10, NAVY_LIGHT)
    _fill(pixels, width, 160, 6, 2, 8, GOLD)
    for wy in range(40, 140, 12):
        for wx in (153, 163, 171):
            colour = GOLD_LIGHT if (wx + wy) % 4 else GOLD
            _fill(pixels, width, wx, wy, 2, 4, colour)
    _fill(pixels, width, 156, 140, 10, 10, GOLD_DARK)
    _fill(pixels, width, 159, 140, 4, 10, GOLD)

    _fill(pixels, width, 0, 150, width, 30, NAVY_DEEP)
    _fill(pixels, width, 0, 150, width, 2, NAVY)
    for x in range(0, width, 12):
        _fill(pixels, width, x, 154, 6, 1, NAVY_LIGHT)
    for y in range(158, 180, 8):
        for x in range(0, width, 16):
            _fill(pixels, width, x + (0 if y % 16 else 8), y, 8, 1, NAVY)
    return pixels


ASSETS = (
    ("panel", 32, 32, 10, _panel, False),
    ("button_normal", 24, 24, 7, lambda: _button(NAVY, NAVY_LIGHT, NAVY_LIGHT, NAVY_DEEP), False),
    ("button_hover", 24, 24, 7, lambda: _button(NAVY_LIGHT, GOLD, NAVY_PALE, NAVY), False),
    ("button_pressed", 24, 24, 7, lambda: _button(GOLD, GOLD_PALE, GOLD_LIGHT, GOLD_DARK), False),
    ("button_disabled", 24, 24, 7, lambda: _button(NAVY_DEEP, NAVY, NAVY, BLACK), False),
    ("button_focus", 24, 24, 7, _focus, True),
    ("menu_backdrop", 320, 180, 0, _backdrop, False),
)


## Sidebar action icons: 12 by 12 pixels, drawn from the letters below. A dot is transparent.
## o outline, w white, b pale blue, B blue, g gold, l gold light, d gold dark, G green, k brown, R red, r dark red, S skin.
ICON_COLOURS = {
    "o": NAVY_DEEP, "w": WHITE, "b": BLUE_PALE, "B": 45, "g": GOLD, "l": GOLD_LIGHT, "d": GOLD_DARK,
    "G": 27, "k": 10, "R": 4, "r": 3, "S": 64, "W": WHITE,
}
ICONS = {
    "home": [
        "............", ".....oo.....", "....oRRo....", "...oRRRRo...", "..oRRRRRRo..", ".oRRRRRRRRo.",
        ".oWWWWWWWWo.", ".oWWWkkWWWo.", ".oWWWkkWWWo.", ".oWWWkkWWWo.", ".oooooooooo.", "............",
    ],
    "park": [
        "............", "....oooo....", "...oGGGGo...", "..oGGGGGGo..", "..oGGGGGGo..", "...oGGGGo...",
        "....oooo....", ".....kk.....", ".....kk.....", ".....kk.....", "....kkkk....", "............",
    ],
    "office": [
        "............", "..oooooooo..", "..oBwBwBBo..", "..oBBBBBwo..", "..oBwBwBBo..", "..oBBBBBwo..",
        "..oBwBwBBo..", "..oBBBBBwo..", "..oBwBwBBo..", "..oddddddo..", "..oddddddo..", "..oooooooo..",
    ],
    "cafe": [
        "............", "....w..w....", "...w..w.....", "....w..w....", "..oooooooo..", "..oWWWWWWoo.",
        "..oWWWWWWWo.", "..oWWWWWWoo.", "...oWWWWo...", "....oooo....", "............", "............",
    ],
    "elevator": [
        "............", ".....oo.....", "....olgo....", "...olllo....", "..ollllllo..", "....oggo....",
        "....oggo....", "....oggo....", "....oggo....", "....oggo....", "....oooo....", "............",
    ],
    "crate": [
        "............", "..oooooooo..", "..okkkkkko..", "..okkkkkko..", "..oooooooo..", "..okkkkkko..",
        "..okkkkkko..", "..okkkkkko..", "..oooooooo..", "............", "............", "............",
    ],
    "staff": [
        "............", "....oooo....", "...oSSSSo...", "...oSSSSo...", "....oooo....", "...oBBBBo...",
        "..oBBBBBBo..", "..oBBBBBBo..", "..oBBBBBBo..", "..oooooooo..", "............", "............",
    ],
    "coin": [
        "............", "...oooooo...", "..oggggggo..", "..ogllllgo..", "..oglggggo..", "..ogggggdo..",
        "..ogggggdo..", "..ogggggdo..", "..oddddddo..", "...oooooo...", "............", "............",
    ],
    "calendar": [
        "............", "..k.k..k.k..", "..oooooooo..", "..oRRRRRRo..", "..oWWWWWWo..", "..oWWWWWWo..",
        "..oWWWWWWo..", "..oWWWWWWo..", "..oWWWWWWo..", "..oooooooo..", "............", "............",
    ],
    "check": [
        "............", "...........o", "..........oG", ".........oGG", "........oGG.", ".o.....oGG..",
        ".oG...oGG...", ".oGG.oGG....", "..oGGGG.....", "...oGG......", "............", "............",
    ],
    "warning": [
        "............", ".....oo.....", ".....oRo....", "....oRRo....", "....oRRo....", "...oRRRRo...",
        "...oRRRRo...", "..oRRRRRRo..", "..oRRoRRo...", "..oRRRRRRo..", "..oooooooo..", "............",
    ],
    "hourglass": [
        "............", ".oooooooooo.", ".oWWWWWWWWo.", "..oWWWWWWo..", "...oWWWWo...", "....oWWo....",
        "....oggo....", "...oggggo...", "..oggggggo..", "..oooooooo..", "............", "............",
    ],
    "pause": [
        "............", "............", "..oooo.oooo.", "..oWWo.oWWo.", "..oWWo.oWWo.", "..oWWo.oWWo.",
        "..oWWo.oWWo.", "..oWWo.oWWo.", "..oWWo.oWWo.", "..oooo.oooo.", "............", "............",
    ],
    "pharmacy": [
        "............", "....oooo....", "....oRRo....", "....oRRo....", ".oooRRRRooo.", ".oRRRRRRRRo.",
        ".oRRRRRRRRo.", ".oooRRRRooo.", "....oRRo....", "....oRRo....", "....oooo....", "............",
    ],
    "gear": [
        "............", ".....oo.....", "..oooggooo..", "..oggggggo..", "..oggooggo..", ".oggo..oggo.",
        ".oggo..oggo.", "..oggooggo..", "..oggggggo..", "..oooggooo..", ".....oo.....", "............",
    ],
}


def _icon(rows):
    pixels = _canvas(12, 12)
    for y, row in enumerate(rows):
        for x, letter in enumerate(row):
            if letter != ".":
                _put(pixels, 12, x, y, ICON_COLOURS[letter])
    return pixels


def add_outputs(outputs, palette):
    """Add every interface texture and its index to the build outputs."""
    global _PALETTE
    _PALETTE = palette
    for name, rows in ICONS.items():
        outputs["ui/icon_%s.png" % name] = png.encode_rgba(12, 12, bytes(_icon(rows)))
    entries = []
    for name, width, height, margin, paint, transparent_center in ASSETS:
        pixels = paint()
        path = "ui/%s.png" % name
        outputs[path] = png.encode_rgba(width, height, bytes(pixels))
        entries.append({
            "name": name,
            "path": name + ".png",
            "width": width,
            "height": height,
            "slice_margin": margin,
            "transparent_center": transparent_center,
        })
    outputs["ui/index.json"] = json.dumps(
        {"schemaVersion": 1, "textures": entries},
        sort_keys=True, separators=(",", ":")).encode("utf-8") + b"\n"
