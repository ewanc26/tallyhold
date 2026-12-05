"""Frontage geometry for a shopfront: the drawn width and where each part sits in it.

A shop variation declares its frontage in cells (2 to 4, default 4). The canvas stays
4 cells wide, and a narrower frontage is drawn from the left edge with the rest
transparent. At 4 cells every value below is the original 64 pixel layout.
"""
from collections import namedtuple

CELL = 16
DEFAULT_CELLS = 4

# Sign board width and door width per frontage. Other parts follow from these.
SIGN_WIDTH = {4: 40, 3: 30, 2: 20}
DOOR_WIDTH = {4: 14, 3: 12, 2: 10}

Front = namedtuple("Front", "cells w sign_x sign_w door_x door_w glass_x glass_w")


def front_for(row):
    cells = row.get("cells", DEFAULT_CELLS)
    w = cells * CELL
    sign_w = SIGN_WIDTH[cells]
    door_w = DOOR_WIDTH[cells]
    door_x = w - 7 - door_w  # 43 at 4 cells: the door ends 3 px short of the right pillar
    glass_x = 4
    glass_w = door_x - 7  # the window ends 4 px short of the door, leaving the wall post
    return Front(cells, w, (w - sign_w) // 2, sign_w, door_x, door_w, glass_x, glass_w)


def scaled(value, sign_w):
    """A width or offset designed for a 40 pixel sign, scaled to this sign; never below 1."""
    return max(1, value * sign_w // 40)
