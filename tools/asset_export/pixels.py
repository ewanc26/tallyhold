"""A small pixel canvas. Each cell holds a master palette index, or None when transparent.

Helpers draw in the same few shapes everywhere: flat rectangles, discs and
shaded slabs lit from the top left. outline() adds the one outline colour
around a finished silhouette. Only characters and objects are outlined;
environment backgrounds are not.
"""
from shading import OUTLINE

NEIGHBOURS = ((1, 0), (-1, 0), (0, 1), (0, -1))


class Canvas:
    def __init__(self, width, height):
        self.width = width
        self.height = height
        self.cells = [None] * (width * height)

    def inside(self, x, y):
        return 0 <= x < self.width and 0 <= y < self.height

    def get(self, x, y):
        return self.cells[y * self.width + x] if self.inside(x, y) else None

    def set(self, x, y, colour):
        if self.inside(x, y):
            self.cells[y * self.width + x] = colour

    def rect(self, x, y, w, h, colour):
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                self.set(xx, yy, colour)

    def disc(self, x, y, w, h, colour):
        """A filled ellipse that fits the box x, y, w, h (pixel centres inside the curve)."""
        for yy in range(h):
            for xx in range(w):
                dx, dy = 2 * xx + 1 - w, 2 * yy + 1 - h
                if dx * dx * h * h + dy * dy * w * w <= w * w * h * h:
                    self.set(x + xx, y + yy, colour)

    def blade(self, x0, y0, x1, y1, ramp):
        """A leaf blade from (x0, y0) out to its tip (x1, y1): a mid line, lit at the tip."""
        steps = max(abs(x1 - x0), abs(y1 - y0), 1)
        for i in range(steps + 1):
            x = x0 + ((x1 - x0) * i * 2 + steps) // (2 * steps)
            y = y0 + ((y1 - y0) * i * 2 + steps) // (2 * steps)
            self.set(x, y, ramp.light if i == steps else ramp.mid)
            if i and i < steps:
                self.set(x, y + 1, ramp.shade)
        return self

    def sphere(self, x, y, w, h, ramp):
        """A disc shaded like a slab: light on the top-left rim, shade on the bottom-right rim."""
        inside = set()
        for yy in range(h):
            for xx in range(w):
                dx, dy = 2 * xx + 1 - w, 2 * yy + 1 - h
                if dx * dx * h * h + dy * dy * w * w <= w * w * h * h:
                    inside.add((x + xx, y + yy))
        for px, py in inside:
            if (px - 1, py) not in inside or (px, py - 1) not in inside:
                colour = ramp.light
            elif (px + 1, py) not in inside or (px, py + 1) not in inside:
                colour = ramp.shade
            else:
                colour = ramp.mid
            self.set(px, py, colour)

    def slab(self, x, y, w, h, ramp):
        """A block lit from the top left: light on top and left, shade below and right."""
        self.rect(x, y, w, h, ramp.mid)
        self.rect(x, y + h - 1, w, 1, ramp.shade)
        self.rect(x + w - 1, y, 1, h, ramp.shade)
        self.rect(x, y, w, 1, ramp.light)
        self.rect(x, y, 1, h, ramp.light)

    def outline(self, colour=OUTLINE, skip=None):
        """Colour each empty cell that touches an opaque cell (4 neighbours).

        skip(x, y) returns True for cells that must stay as they are, for example an
        opening where another layer's pixels show through, or a row another layer draws.
        """
        edge = []
        for y in range(self.height):
            for x in range(self.width):
                if skip is not None and skip(x, y):
                    continue
                if self.get(x, y) is None and any(
                        self.get(x + dx, y + dy) is not None for dx, dy in NEIGHBOURS):
                    edge.append((x, y))
        for x, y in edge:
            self.set(x, y, colour)
        return self

    def colours(self):
        return {c for c in self.cells if c is not None}

    def rgba(self, palette):
        """Return RGBA bytes, using the master palette colours (0xRRGGBB) for each index."""
        out = bytearray(self.width * self.height * 4)
        for i, cell in enumerate(self.cells):
            if cell is None:
                continue
            colour = palette[cell]
            out[i * 4:i * 4 + 4] = bytes(((colour >> 16) & 0xFF, (colour >> 8) & 0xFF,
                                          colour & 0xFF, 255))
        return bytes(out)
