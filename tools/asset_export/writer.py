"""Writes build outputs under the output root.

Only the sprites/, palettes/, animations/ and ui/ folders are owned by the exporter. Their
generated PNG and JSON files are removed before writing, so a deleted
variation does not leave a stale atlas behind. Other files are left alone.
"""
import os

OWNED_FOLDERS = ("sprites", "palettes", "animations", "ui")
OWNED_SUFFIXES = (".png", ".json")


def _clear(out_dir):
    for folder in OWNED_FOLDERS:
        base = os.path.join(out_dir, folder)
        if not os.path.isdir(base):
            continue
        for dirpath, _, files in os.walk(base):
            for name in files:
                if name.endswith(OWNED_SUFFIXES):
                    os.remove(os.path.join(dirpath, name))


def write_all(out_dir, outputs):
    """Write every output and return the sorted list of relative paths written."""
    _clear(out_dir)
    for rel in sorted(outputs):
        path = os.path.join(out_dir, rel)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "wb") as handle:
            handle.write(outputs[rel])
    return sorted(outputs)
