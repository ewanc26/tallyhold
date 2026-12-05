"""Citizen head layers: hats, hair and glasses. Each is drawn over the face in the shirt layer.

Style 0 of hat and glasses is "none": the layer is empty, as brief 5.2 allows.
Hair styles are 12 silhouettes; hats are 7 shapes plus none.
"""
from shading import OUTLINE, GREY_DARK, GREY_LIGHT, GREY_MID, WHITE, hair_ramp, neutral, ramp_for


def paint_hat(c, style, row):
    r = ramp_for(row["palette"])
    if style == 0:
        return
    if style == 1:  # beanie with a ribbed band
        c.slab(3, 0, 10, 4, r)
        for x in range(4, 12, 2):
            c.set(x, 2, r.dark)
    elif style == 2:  # cap: crown, button and a brim toward the viewer
        c.slab(4, 0, 8, 3, r)
        c.set(7, 0, r.highlight)
        c.rect(3, 3, 10, 1, r.shade)
    elif style == 3:  # top hat: tall grey crown, coloured band, wide brim
        grey = neutral(GREY_LIGHT, GREY_MID, GREY_DARK)
        c.slab(5, 0, 6, 4, grey)
        c.rect(5, 2, 6, 1, r.mid)
        c.rect(2, 3, 12, 1, GREY_DARK)
    elif style == 4:  # bowler: rounded crown on a narrow brim
        c.sphere(4, 0, 8, 4, r)
        c.rect(2, 3, 12, 1, r.shade)
    elif style == 5:  # party cone with a pompom
        for y in range(4):
            c.rect(7 - y, y, 2 + 2 * y, 1, r.mid if y % 2 == 0 else WHITE)
        c.set(7, 0, r.highlight)
        c.set(8, 0, r.highlight)
    elif style == 6:  # hard hat: a dome and a brim
        c.sphere(3, 0, 10, 4, r)
        c.rect(2, 3, 12, 1, r.shade)
        c.set(5, 1, r.highlight)
    else:  # beret: flat disc with a stalk
        c.sphere(2, 1, 12, 3, r)
        c.rect(7, 0, 2, 1, r.shade)
    c.outline()


def paint_hair(c, style, row):
    r = hair_ramp(row["palette"])
    cap = lambda: c.slab(4, 2, 8, 3, r)  # noqa: E731 - a short local helper
    if style == 0:  # short crop
        cap()
        c.rect(3, 4, 1, 2, r.mid)
        c.rect(12, 4, 1, 2, r.shade)
        c.rect(5, 5, 3, 1, r.mid)
    elif style == 1:  # bob to the jaw
        cap()
        c.rect(3, 4, 2, 6, r.mid)
        c.rect(11, 4, 2, 6, r.shade)
        c.rect(3, 9, 10, 1, r.shade)
    elif style == 2:  # long hair over the shoulders
        cap()
        c.rect(2, 4, 2, 12, r.mid)
        c.rect(12, 4, 2, 12, r.shade)
    elif style == 3:  # bun on top of the head
        cap()
        c.sphere(6, 0, 4, 3, r)
        c.rect(3, 4, 1, 2, r.mid)
        c.rect(12, 4, 1, 2, r.shade)
    elif style == 4:  # ponytail falling behind the right ear
        cap()
        c.slab(12, 4, 2, 6, r)
        c.set(12, 4, GREY_LIGHT)
    elif style == 5:  # afro: a ring round the face
        c.sphere(1, 0, 14, 10, r)
        c.rect(4, 2, 8, 9, None)
    elif style == 6:  # spiky
        cap()
        for x, y in ((4, 1), (6, 0), (8, 0), (10, 1), (12, 2)):
            c.set(x, y, r.light)
    elif style == 7:  # side parting: a swept fringe over the right half
        cap()
        c.rect(7, 4, 5, 1, r.mid)
        c.rect(3, 4, 1, 2, r.mid)
    elif style == 8:  # buzz cut
        c.rect(4, 2, 8, 1, r.light)  # crown, lit from above
        c.rect(3, 3, 10, 1, r.mid)  # hairline
        c.rect(3, 4, 1, 2, r.mid)
        c.rect(12, 4, 1, 2, r.shade)
    elif style == 9:  # pigtails with ties
        cap()
        c.slab(1, 4, 2, 6, r)
        c.slab(13, 4, 2, 6, r)
        c.set(2, 4, GREY_LIGHT)
        c.set(13, 4, GREY_LIGHT)
    elif style == 10:  # mohawk: a central strip and shaved sides
        c.slab(6, 0, 4, 5, r)
    else:  # wavy shoulder length
        cap()
        c.rect(3, 4, 1, 4, r.mid)
        c.rect(12, 4, 1, 4, r.shade)
        for x, y in ((2, 7), (3, 8), (12, 8), (13, 7)):
            c.set(x, y, r.mid)
    c.outline()


def paint_glasses(c, style, row):
    """Glasses sit in the 3-row glasses box (rows 6 to 8): a frame row over two rows of lens."""
    if style == 0:
        return
    frame = GREY_DARK
    lens = GREY_LIGHT
    if style == 1:  # round: two lenses on a short bridge
        c.rect(4, 6, 3, 3, lens)
        c.rect(9, 6, 3, 3, lens)
        c.rect(4, 6, 3, 1, frame)
        c.rect(9, 6, 3, 1, frame)
        c.rect(7, 6, 2, 1, frame)
    elif style == 2:  # square frames: a frame block with its lens in the upper two rows
        c.rect(3, 6, 5, 3, frame)
        c.rect(9, 6, 5, 3, frame)
        c.rect(4, 6, 3, 2, lens)
        c.rect(10, 6, 3, 2, lens)
    elif style == 3:  # sunglasses: dark lenses
        c.rect(3, 6, 5, 3, OUTLINE)
        c.rect(9, 6, 5, 3, OUTLINE)
        c.rect(7, 6, 2, 1, OUTLINE)
    elif style == 4:  # half-moon: lit lenses above a frame bar on the lower edge
        c.rect(4, 7, 3, 1, lens)
        c.rect(9, 7, 3, 1, lens)
        c.rect(4, 8, 3, 1, frame)
        c.rect(9, 8, 3, 1, frame)
        c.rect(7, 6, 2, 1, frame)
    else:  # monocle on the right eye, with a chain
        c.rect(9, 6, 3, 3, frame)
        c.rect(10, 7, 1, 2, lens)
        c.set(12, 8, GREY_MID)
        c.set(12, 9, GREY_MID)
