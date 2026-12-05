"""Reads optional per-slot source PNGs from art/source/<template>/<slot>/<variation name>.png.

A slot with no source folder, or with an empty one, falls back to the
placeholder shapes in render.py. A slot that has source PNGs must have
exactly one per variation, each at the template's canvas size.
"""
import os

import png
from loader import DataError


def _slot_names(rows, slot_id):
    return sorted({row["name"] for row in rows if row.get("slot") == slot_id})


def load(source_dir, data):
    """Return {(template, slot id): {variation name: RGBA bytes}} for slots with source PNGs."""
    found, errors = {}, []
    if not os.path.isdir(source_dir):
        return found
    for name in sorted(data["templates"]):
        tpl = data["templates"][name]
        rows = data["variations"].get(name, {}).get("variations", [])
        width, height = tpl["canvas"]["width"], tpl["canvas"]["height"]
        for slot in tpl["slots"]:
            folder = os.path.join(source_dir, name, slot["id"])
            if not os.path.isdir(folder):
                continue
            files = sorted(f for f in os.listdir(folder) if f.endswith(".png"))
            if not files:
                continue
            wanted = _slot_names(rows, slot["id"])
            have = [f[: -len(".png")] for f in files]
            where = "art/source/%s/%s" % (name, slot["id"])
            for missing in sorted(set(wanted) - set(have)):
                errors.append("%s: no source PNG for variation '%s'" % (where, missing))
            for extra in sorted(set(have) - set(wanted)):
                errors.append("%s: '%s.png' matches no variation" % (where, extra))
            pixels = {}
            for fname in files:
                variation = fname[: -len(".png")]
                if variation not in wanted:
                    continue
                with open(os.path.join(folder, fname), "rb") as handle:
                    try:
                        w, h, rgba = png.decode_rgba(handle.read())
                    except ValueError as exc:
                        errors.append("%s/%s: %s" % (where, fname, exc))
                        continue
                if (w, h) != (width, height):
                    errors.append("%s/%s: is %dx%d, template canvas is %dx%d"
                                  % (where, fname, w, h, width, height))
                    continue
                pixels[variation] = rgba
            found[(name, slot["id"])] = pixels
    if errors:
        raise DataError(errors)
    return {key: value for key, value in found.items() if value}
