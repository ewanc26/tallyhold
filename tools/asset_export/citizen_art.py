"""Draws one citizen slot. Layer order is set by the template's drawOrder, not here.

The body layer holds the face, neck, arms, legs and feet. Garments that overlap the arms leave
those cells to the body: the shirt and trousers outlines skip them, and the trousers
clear them, so a bare arm shows through where no sleeve covers it. Legs and feet are left to
the body the same way, but the trousers do not clear them: long trousers paint over the legs,
and shorts leave the knees clear so the body's skin shows, with no outline on the knees.
"""
import citizen_body
import citizen_head


def paint(canvas, slot, row):
    style = row["style"]
    body = citizen_body.body_cells(canvas.width, canvas.height)
    legs = citizen_body.leg_cells(canvas.width, canvas.height)
    if slot == "body":
        citizen_body.paint_body(canvas, row["swap"])
    elif slot == "shirt":
        citizen_body.paint_shirt(canvas, style, row)
        canvas.outline(skip=lambda x, y: (x, y) in body)
    elif slot == "trousers":
        citizen_body.paint_trousers(canvas, style, row)
        for x, y in body:
            canvas.set(x, y, None)
        # row 21 and below belong to the shoes; the legs stay outline-free so bare knees show
        canvas.outline(skip=lambda x, y: y >= 21 or (x, y) in body or (x, y) in legs)
    elif slot == "shoes":
        citizen_body.paint_shoes(canvas, style, row)
        canvas.outline()
    elif slot == "hair":
        citizen_head.paint_hair(canvas, style, row)
    elif slot == "glasses":
        citizen_head.paint_glasses(canvas, style, row)
    elif slot == "hat":
        citizen_head.paint_hat(canvas, style, row)
    else:
        raise ValueError("citizen has no slot %r" % slot)
    return canvas
