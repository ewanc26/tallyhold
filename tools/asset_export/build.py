"""Builds every output file as bytes, keyed by path relative to the output root.

Outputs:
  sprites/layers/<template>/<slot>.png   one strip per slot, one frame per variation
  sprites/<template>_atlas.png           all frames of a template in a grid
  sprites/<template>_atlas.json          index of the atlas and its layers
  palettes/master.png, palettes/master.json
"""
import json

import painters
import png
import render

COLUMNS = 8
SWATCH_PX = 8


def _dump(value):
    return json.dumps(value, sort_keys=True, separators=(", ", ": "))


def _json_rows(header, key, rows):
    """JSON with one row per line, so large indexes stay readable and diff cleanly."""
    lines = ["{"]
    for name in sorted(header):
        lines.append("  %s: %s," % (json.dumps(name), _dump(header[name])))
    lines.append("  %s: [" % json.dumps(key))
    for i, row in enumerate(rows):
        lines.append("    %s%s" % (_dump(row), "," if i < len(rows) - 1 else ""))
    lines += ["  ]", "}", ""]
    return "\n".join(lines).encode("utf-8")


def _draw_order(tpl):
    """Slots back to front: the template's drawOrder when given, else its slot list."""
    order = tpl.get("drawOrder")
    if order is None:
        return tpl["slots"]
    by_id = {slot["id"]: slot for slot in tpl["slots"]}
    return [by_id[sid] for sid in order]


def _template_outputs(name, tpl, rows, sources, colours, outputs):
    width, height = tpl["canvas"]["width"], tpl["canvas"]["height"]
    slots = {slot["id"]: slot for slot in tpl["slots"]}
    frames = []
    for row in rows:
        slot = slots[row["slot"]]
        source = sources.get((name, row["slot"]), {}).get(row["name"])
        if source is None:
            source = painters.paint_rgba(name, tpl, row, colours)
        if source is None:
            source = render.placeholder(width, height, slot["box"], row["style"],
                                        colours[row["palette"]])
        frames.append(source)
    layers = []
    for slot in _draw_order(tpl):
        indexes = [i for i, row in enumerate(rows) if row["slot"] == slot["id"]]
        strip = render.layer_strip([frames[i] for i in indexes], width, height)
        outputs["sprites/layers/%s/%s.png" % (name, slot["id"])] = png.encode_rgba(
            len(indexes) * width, height, strip)
        layers.append({"file": "layers/%s/%s.png" % (name, slot["id"]),
                       "frames": len(indexes), "slot": slot["id"]})
    sheet_rows = -(-len(rows) // COLUMNS)
    sheet = render.atlas_sheet(frames, width, height, COLUMNS)
    outputs["sprites/%s_atlas.png" % name] = png.encode_rgba(
        COLUMNS * width, sheet_rows * height, sheet)
    index = []
    for k, row in enumerate(rows):
        entry = dict(row)
        entry["x"] = (k % COLUMNS) * width
        entry["y"] = (k // COLUMNS) * height
        index.append(entry)
    header = {"anchor": tpl["anchor"], "columns": COLUMNS, "frameHeight": height,
              "frameWidth": width, "layers": layers, "schemaVersion": 1, "template": name}
    outputs["sprites/%s_atlas.json" % name] = _json_rows(header, "frames", index)


def _palette_outputs(palette, outputs):
    colours = palette["colours"]
    size = len(colours)
    cols = COLUMNS
    rows = -(-size // cols)
    width, height = cols * SWATCH_PX, rows * SWATCH_PX
    pixels = bytearray(width * height * 4)
    for k, colour in enumerate(colours):
        r, g, b = (colour >> 16) & 0xFF, (colour >> 8) & 0xFF, colour & 0xFF
        frame = bytes((r, g, b, 255)) * (SWATCH_PX * SWATCH_PX)
        x0, y0 = (k % cols) * SWATCH_PX, (k // cols) * SWATCH_PX
        render.blit(pixels, width, frame, SWATCH_PX, SWATCH_PX, x0, y0)
    outputs["palettes/master.png"] = png.encode_rgba(width, height, bytes(pixels))
    outputs["palettes/master.json"] = _json_rows(
        {"schemaVersion": 1, "size": size}, "colours", colours)


def build_all(data, sources):
    """Return {relative path: bytes} for every output file."""
    outputs = {}
    colours = data["palette"]["colours"]
    for name in sorted(data["templates"]):
        rows = data["variations"][name]["variations"]
        _template_outputs(name, data["templates"][name], rows, sources, colours, outputs)
    _palette_outputs(data["palette"], outputs)
    return outputs
