"""Animation frames and the clip index.

For each clip and each slot it animates, one strip holds one row per variation of that slot
(in data order) and one column per frame. A frame is the variation painted at the frame's pose,
then moved by the frame's integer shift. A frame with no shift and pose 0 is the static layer.

Outputs:
  animations/<template>/<clip>/<slot>.png   frame strip, frame width x frame height per cell
  animations/index.json                      every clip: fps, loop, frames, strips (strips back to front)

Output is deterministic: sorted iteration, integer maths, no timestamps.
"""
import json

import painters
import png
import render
from loader import DataError
from pixels import Canvas


def _move(canvas, dx, dy):
    """A copy of canvas moved by (dx, dy), and the number of opaque cells that fall off it."""
    moved = Canvas(canvas.width, canvas.height)
    lost = 0
    for y in range(canvas.height):
        for x in range(canvas.width):
            colour = canvas.get(x, y)
            if colour is None:
                continue
            if canvas.inside(x + dx, y + dy):
                moved.set(x + dx, y + dy, colour)
            else:
                lost += 1
    return moved, lost


def _offset(frame, slot_id):
    """The [dx, dy] a frame gives one slot: its override if it has one, else its base shift."""
    overrides = frame.get("slots") or {}
    if slot_id in overrides:
        return overrides[slot_id][0], overrides[slot_id][1]
    return frame.get("dx", 0), frame.get("dy", 0)


def _strip(stem, tpl, clip, slot_id, rows, colours, errors):
    """(frame count, strip PNG bytes, variation ids in row order) for one clip and slot."""
    width, height = tpl["canvas"]["width"], tpl["canvas"]["height"]
    styles = clip.get("styles")
    chosen = [row for row in rows if row["slot"] == slot_id
              and (styles is None or row["style"] in styles)]
    frames = []
    for row in chosen:
        for frame in clip["frames"]:
            painted = painters.paint_canvas(
                stem, tpl, dict(row, pose=frame.get("pose", 0)))
            dx, dy = _offset(frame, slot_id)
            moved, lost = _move(painted, dx, dy)
            if lost:
                errors.append("animations/%s.json clip '%s': slot '%s' variation '%s' loses %d "
                              "opaque cell(s) when moved by (%d, %d)"
                              % (stem, clip["name"], slot_id, row["id"], lost, dx, dy))
            frames.append(moved.rgba(colours))
    count = len(clip["frames"])
    sheet = render.atlas_sheet(frames, width, height, count)
    data = png.encode_rgba(count * width, len(chosen) * height, sheet)
    return count, data, [row["id"] for row in chosen]


def _back_to_front(tpl):
    """Slots in draw order, so a Godot layer stack can draw the strips in list order.
    Same rule as build._draw_order, which this module cannot import without a cycle."""
    order = tpl.get("drawOrder")
    if order is None:
        return tpl["slots"]
    by_id = {slot["id"]: slot for slot in tpl["slots"]}
    return [by_id[sid] for sid in order]


def _clip_entries(stem, tpl, clip, rows, colours, outputs, errors):
    """Add one strip per animated slot for a clip, and return its index entry."""
    width, height = tpl["canvas"]["width"], tpl["canvas"]["height"]
    slot_ids = clip.get("slots") or [s["id"] for s in tpl["slots"]]
    strips = []
    frame_count = len(clip["frames"])
    for slot in _back_to_front(tpl):
        if slot["id"] not in slot_ids:
            continue
        count, data, ids = _strip(stem, tpl, clip, slot["id"], rows, colours, errors)
        rel = "animations/%s/%s/%s.png" % (stem, clip["name"], slot["id"])
        outputs[rel] = data
        strips.append({"slot": slot["id"], "file": rel[len("animations/"):],
                       "variations": ids})
    return {"id": "%s.%s" % (stem, clip["name"]), "template": stem, "name": clip["name"],
            "fps": clip["fps"], "loop": clip["loop"], "frames": frame_count,
            "frameWidth": width, "frameHeight": height, "strips": strips}


def add_outputs(data, outputs):
    """Add every clip strip and animations/index.json to outputs. Raises DataError on lost cells."""
    colours = data["palette"]["colours"]
    errors = []
    clips = []
    for stem in sorted(data["animations"]):
        tpl = data["templates"][stem]
        rows = data["variations"][stem]["variations"]
        for clip in sorted(data["animations"][stem]["clips"], key=lambda c: c["name"]):
            clips.append(_clip_entries(stem, tpl, clip, rows, colours, outputs, errors))
    if errors:
        raise DataError(errors)
    index = {"schemaVersion": 1, "clips": sorted(clips, key=lambda c: c["id"])}
    outputs["animations/index.json"] = (
        json.dumps(index, indent=2, sort_keys=True) + "\n").encode("utf-8")
    return outputs
