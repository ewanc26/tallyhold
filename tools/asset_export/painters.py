"""Maps each template to its painter. A painter draws one variation onto a canvas.

Painters are pure: the same row always gives the same pixels. Source PNGs
(sources.py) override a painter for a variation that has one.
"""
import citizen_art
import furniture_art
import rooms_interior
import amenity_art
import rooms_public
import shop_art
from pixels import Canvas

PAINTERS = {
    "citizen": citizen_art.paint,
    "furniture": furniture_art.paint,
    "shop": shop_art.paint,
    "office": rooms_interior.paint_office,
    "home": rooms_interior.paint_home,
    "lobby": rooms_public.lobby,
    "amenity": amenity_art.amenity,
}


def paint_canvas(name, tpl, row):
    """The drawn Canvas for one variation. Every template in data/templates has a painter."""
    painter = PAINTERS.get(name)
    if painter is None:
        raise KeyError("no painter for template %r" % name)
    canvas = Canvas(tpl["canvas"]["width"], tpl["canvas"]["height"])
    return painter(canvas, row["slot"], row)


def paint_rgba(name, tpl, row, colours):
    """RGBA bytes for one variation."""
    return paint_canvas(name, tpl, row).rgba(colours)
