"""Maps each template to its painter. A painter draws one variation onto a canvas.

A template with no painter yet returns None, and the build falls back to the
placeholder shapes in render.py.
"""
import citizen_art
import furniture_art
import shop_art
from pixels import Canvas

PAINTERS = {
    "citizen": citizen_art.paint,
    "furniture": furniture_art.paint,
    "shop": shop_art.paint,
}


def paint_canvas(name, tpl, row):
    """The drawn Canvas for one variation, or None when the template has no painter."""
    painter = PAINTERS.get(name)
    if painter is None:
        return None
    canvas = Canvas(tpl["canvas"]["width"], tpl["canvas"]["height"])
    return painter(canvas, row["slot"], row)


def paint_rgba(name, tpl, row, colours):
    """RGBA bytes for one variation, or None when the template has no painter."""
    canvas = paint_canvas(name, tpl, row)
    return None if canvas is None else canvas.rgba(colours)
