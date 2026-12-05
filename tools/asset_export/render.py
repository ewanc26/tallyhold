"""Copies RGBA frames into layer strips and atlas sheets.

Frames are drawn by the painters (painters.py), or taken from a source PNG (sources.py).
"""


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
