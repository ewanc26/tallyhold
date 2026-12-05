"""Checks the data before anything is drawn.

Every problem is collected, then raised together as one DataError.
"""
import anim_check
from loader import DataError


def _int(value):
    return isinstance(value, int) and not isinstance(value, bool)


def _dim(slot, key):
    value = slot.get(key)
    return value if _int(value) and value >= 1 else 0


def _check_palette(palette, errors):
    size = palette.get("size")
    colours = palette.get("colours")
    if not _int(size) or size <= 0:
        errors.append("palettes/master.json: size must be a positive integer")
        return 0
    if not isinstance(colours, list) or len(colours) != size:
        found = len(colours) if isinstance(colours, list) else "no"
        errors.append("palettes/master.json: expected %d colours, found %s" % (size, found))
        return 0
    for i, colour in enumerate(colours):
        if not _int(colour) or not 0 <= colour <= 0xFFFFFF:
            errors.append("palettes/master.json: colour %d is not a 24-bit integer" % i)
    if len(set(colours)) != len(colours):
        errors.append("palettes/master.json: colours must be unique")
    return size


def _check_shops(shops, errors):
    for stem in sorted(shops):
        if shops[stem].get("id") != stem:
            errors.append("shops/%s.json: id must equal the file name" % stem)
    return set(shops)


def _check_box(where, box, width, height, errors):
    if not isinstance(box, dict):
        errors.append("%s: box is missing" % where)
        return
    x, y, w, h = box.get("x"), box.get("y"), box.get("w"), box.get("h")
    if not all(_int(v) for v in (x, y, w, h)) or w <= 0 or h <= 0:
        errors.append("%s: box needs integer x, y and positive w, h" % where)
    elif x < 0 or y < 0 or x + w > width or y + h > height:
        errors.append("%s: box lies outside the canvas" % where)


def _check_shopfront(where, tpl, width, height, cell, errors):
    width_cells = tpl.get("width") or {}
    lo, hi = width_cells.get("minCells"), width_cells.get("maxCells")
    if not (_int(lo) and _int(hi) and 2 <= lo <= hi <= 4):
        errors.append("%s: width minCells and maxCells must be whole numbers from 2 to 4" % where)
    elif width != hi * cell:
        errors.append("%s: canvas width must be maxCells x cellPx" % where)
    high = tpl.get("heightCells")
    if not _int(high) or high * cell != height:
        errors.append("%s: canvas height must be heightCells x cellPx" % where)


def _check_template(name, tpl, errors):
    where = "templates/%s.json" % name
    if tpl.get("id") != name:
        errors.append("%s: id must equal the file name" % where)
    if tpl.get("schemaVersion") != 1:
        errors.append("%s: schemaVersion must be 1" % where)
    canvas = tpl.get("canvas") or {}
    width, height = canvas.get("width"), canvas.get("height")
    if not (_int(width) and _int(height) and width > 0 and height > 0):
        errors.append("%s: canvas width and height must be positive integers" % where)
        return
    anchor = tpl.get("anchor") or {}
    ax, ay = anchor.get("x"), anchor.get("y")
    if not (_int(ax) and _int(ay) and 0 <= ax <= width and 0 <= ay <= height):
        errors.append("%s: anchor must lie inside the canvas" % where)
    cell = tpl.get("cellPx")
    if cell is not None:
        if not _int(cell) or cell <= 0 or width % cell or height % cell:
            errors.append("%s: canvas must be whole cells of cellPx" % where)
            cell = None
    if "width" in tpl:
        if cell is None:
            errors.append("%s: a shopfront needs cellPx" % where)
        else:
            _check_shopfront(where, tpl, width, height, cell, errors)
    footprint = tpl.get("footprint")
    if footprint is not None:
        lo, hi = footprint.get("minCells"), footprint.get("maxCells")
        if not (_int(lo) and _int(hi) and 1 <= lo <= hi):
            errors.append("%s: footprint needs 1 <= minCells <= maxCells" % where)
    slots = tpl.get("slots")
    if not isinstance(slots, list) or not slots:
        errors.append("%s: slots must be a non-empty list" % where)
        return
    seen = set()
    for slot in slots:
        if not isinstance(slot, dict):
            errors.append("%s: every slot must be an object" % where)
            continue
        sid = slot.get("id")
        if not isinstance(sid, str) or not sid:
            errors.append("%s: every slot needs an id" % where)
            continue
        if sid in seen:
            errors.append("%s: duplicate slot '%s'" % (where, sid))
        seen.add(sid)
        if not (_dim(slot, "styles") and _dim(slot, "swaps")):
            errors.append("%s: slot '%s' needs integer styles and swaps of at least 1" % (where, sid))
        _check_box("%s slot '%s'" % (where, sid), slot.get("box"), width, height, errors)
    order = tpl.get("drawOrder")
    if order is not None:
        if not isinstance(order, list) or sorted(order, key=str) != sorted(seen, key=str):
            errors.append("%s: drawOrder must list every slot id exactly once" % where)


def _frontage_ok(cells):
    return _int(cells) and 2 <= cells <= 4


def _check_variation_row(where, row, slots, per_set, shop_ids, palette_size, errors):
    """Return (set key, slot id, style, swap, palette) for a valid row, else None."""
    vid = row.get("id")
    label = "%s '%s'" % (where, vid)
    slot = slots.get(row.get("slot"))
    if slot is None:
        errors.append("%s names unknown slot %r" % (label, row.get("slot")))
        return None
    shop = row.get("shop")
    if per_set:
        if shop not in shop_ids:
            errors.append("%s names unknown shop type %r" % (label, shop))
            return None
    elif "shop" in row:
        errors.append("%s has a shop field, but this template is not per shop type" % label)
        return None
    if "cells" in row and not _frontage_ok(row["cells"]):
        errors.append("%s has cells %r: a shopfront width must be a whole number from 2 to 4"
                      % (label, row["cells"]))
        return None
    style, swap, palette = row.get("style"), row.get("swap"), row.get("palette")
    if not _int(style) or not 0 <= style < _dim(slot, "styles"):
        errors.append("%s has style %r out of range" % (label, style))
        return None
    if not _int(swap) or not 0 <= swap < _dim(slot, "swaps"):
        errors.append("%s has swap %r out of range" % (label, swap))
        return None
    if not _int(palette) or not 0 <= palette < palette_size:
        errors.append("%s has palette index %r, not in the master palette (size %d)"
                      % (label, palette, palette_size))
        return None
    return shop, row["slot"], style, swap, palette


def _check_frontages(where, rows, per_set, errors):
    """Every slot of one shop type shares one frontage width, so the layers line up."""
    widths = {}
    for row in rows:
        if not isinstance(row, dict):
            continue
        if not per_set:
            if "cells" in row:
                errors.append("%s: variation '%s' sets cells, but only shop templates have a frontage"
                              % (where, row.get("id")))
            continue
        widths.setdefault(row.get("shop"), set()).add(row.get("cells", 4))
    for shop in sorted(widths, key=str):
        if len(widths[shop]) > 1:
            errors.append("%s: shop '%s' mixes frontage widths %s; every slot must share one"
                          % (where, shop, sorted(widths[shop])))


def _check_variations(name, tpl, file_data, palette_size, shop_ids, errors):
    where = "variations/%s.json" % name
    if file_data is None:
        errors.append("%s: missing" % where)
        return
    if file_data.get("template") != name:
        errors.append("%s: template must equal the file name" % where)
    rows = file_data.get("variations")
    if not isinstance(rows, list):
        errors.append("%s: variations must be a list" % where)
        return
    per_set = tpl.get("perSet") == "shopType"
    if per_set and not shop_ids:
        errors.append("%s: a shop template needs at least one file in shops/" % where)
        return
    raw_slots = tpl.get("slots")
    raw_slots = raw_slots if isinstance(raw_slots, list) else []
    slots = {s["id"]: s for s in raw_slots if isinstance(s, dict) and "id" in s}
    ids, grouped = set(), {}
    for row in rows:
        if not isinstance(row, dict) or not isinstance(row.get("id"), str):
            errors.append("%s: every variation needs a string id" % where)
            continue
        vid = row["id"]
        if vid in ids:
            errors.append("%s: duplicate id '%s'" % (where, vid))
        ids.add(vid)
        parsed = _check_variation_row(where, row, slots, per_set, shop_ids, palette_size, errors)
        if parsed is not None:
            shop, slot_id, style, swap, palette = parsed
            grouped.setdefault((shop, slot_id), []).append((style, swap, palette))
    _check_frontages(where, rows, per_set, errors)
    for shop in (sorted(shop_ids) if per_set else [None]):
        for slot_id, slot in slots.items():
            label = slot_id if shop is None else "%s/%s" % (shop, slot_id)
            got = grouped.get((shop, slot_id), [])
            if not got:
                errors.append("%s: slot '%s' has no variations" % (where, label))
                continue
            expected = {(st, sw) for st in range(_dim(slot, "styles"))
                        for sw in range(_dim(slot, "swaps"))}
            pairs = [(st, sw) for st, sw, _ in got]
            if len(pairs) != len(set(pairs)) or set(pairs) != expected:
                errors.append("%s: slot '%s' needs %d variations (styles x swaps), found %d"
                              % (where, label, len(expected), len(got)))
            palettes = [pal for _, _, pal in got]
            if len(set(palettes)) != len(palettes):
                errors.append("%s: slot '%s' repeats a palette index" % (where, label))


def _check_budget(budget, n_templates, n_variants, errors):
    templates = budget.get("templates") or {}
    variants = budget.get("variants") or {}
    bounds = [templates.get("min"), templates.get("max"), variants.get("min"), variants.get("max")]
    if not all(_int(b) for b in bounds):
        errors.append("asset_budget.json: templates and variants need integer min and max")
        return
    if not templates["min"] <= n_templates <= templates["max"]:
        errors.append("template count %d is outside the budget %d to %d (asset_budget.json)"
                      % (n_templates, templates["min"], templates["max"]))
    if not variants["min"] <= n_variants <= variants["max"]:
        errors.append("variant count %d is outside the budget %d to %d (brief 5.7)"
                      % (n_variants, variants["min"], variants["max"]))


def check(data):
    """Validate the loaded data. Return a summary dict, or raise DataError."""
    errors = []
    palette_size = _check_palette(data["palette"], errors)
    shop_ids = _check_shops(data["shops"], errors)
    templates = data["templates"]
    for name in sorted(templates):
        _check_template(name, templates[name], errors)
    for name in sorted(templates):
        _check_variations(name, templates[name], data["variations"].get(name),
                          palette_size, shop_ids, errors)
    for name in sorted(data["variations"]):
        if name not in templates:
            errors.append("variations/%s.json has no matching template" % name)
    counts = {}
    for name in templates:
        rows = (data["variations"].get(name) or {}).get("variations")
        counts[name] = len(rows) if isinstance(rows, list) else 0
    total = sum(counts.values())
    _check_budget(data["budget"], len(templates), total, errors)
    anim_check.check(data.get("animations", {}), templates, errors)
    if errors:
        raise DataError(errors)
    return {"templates": len(templates), "variants": total, "per_template": counts}
