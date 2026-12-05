"""Draws one RGBA frame per variation, and copies frames into layer strips and atlases.

A variation with a source PNG uses it. Otherwise it gets a placeholder shape:
the shape depends on the style, and the colour is its master palette entry.
"""

SHAPES = ("rect", "ellipse", "diamond")


def _rgb(colour):
    return (colour >> 16) & 0xFF, (colour >> 8) & 0xFF, colour & 0xFF


def _inside(shape, x, y, w, h):
    dx, dy = 2 * x + 1 - w, 2 * y + 1 - h
    if shape == "rect":
        return True
    if shape == "ellipse":
        return dx * dx * h * h + dy * dy * w * w <= w * w * h * h
    return abs(dx) * h + abs(dy) * w <= w * h


def placeholder(width, height, box, style, colour):
    """Return one transparent canvas with a placeholder shape drawn in its box."""
    pixels = bytearray(width * height * 4)
    r, g, b = _rgb(colour)
    shape = SHAPES[style % len(SHAPES)]
    bw, bh = box["w"], box["h"]
    for y in range(bh):
        for x in range(bw):
            if not _inside(shape, x, y, bw, bh):
                continue
            i = ((box["y"] + y) * width + box["x"] + x) * 4
            pixels[i:i + 4] = bytes((r, g, b, 255))
    return bytes(pixels)


def blit(dst, dst_width, src, src_width, src_height, x, y):
    """Copy an RGBA block into dst at (x, y)."""
    row = src_width * 4
    for r in range(src_height):
        start = ((y + r) * dst_width + x) * 4
        dst[start:start + row] = src[r * row:(r + 1) * row]


def layer_strip(frames, width, height):
    """Place frames side by side, one row per frame, for one slot."""
    strip = bytearray(len(frames) * width * height * 4)
    for k, frame in enumerate(frames):
        blit(strip, len(frames) * width, frame, width, height, k * width, 0)
    return bytes(strip)


def atlas_sheet(frames, width, height, columns):
    """Pack frames into a grid, row by row."""
    rows = -(-len(frames) // columns)
    sheet = bytearray(columns * width * rows * height * 4)
    for k, frame in enumerate(frames):
        blit(sheet, columns * width, frame, width, height,
             (k % columns) * width, (k // columns) * height)
    return bytes(sheet)
