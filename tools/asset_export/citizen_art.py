"""Draws one citizen slot. Layer order is set by the template's drawOrder, not here."""
import citizen_body
import citizen_head


def paint(canvas, slot, row):
    style = row["style"]
    if slot == "shirt":
        citizen_body.paint_base(canvas)
        citizen_body.paint_shirt(canvas, style, row)
        canvas.outline()
    elif slot == "trousers":
        citizen_body.paint_trousers(canvas, style, row)
        canvas.outline(skip=lambda x, y: y >= 21)  # row 21 and below belong to the shoes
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
