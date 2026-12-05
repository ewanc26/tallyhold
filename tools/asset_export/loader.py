"""Reads the data files that the asset exporter consumes.

Every problem found while reading is collected into one DataError, so the
caller can print them all at once.
"""
import json
import os


class DataError(Exception):
    """Raised when the data cannot be read or fails validation."""

    def __init__(self, messages):
        self.messages = list(messages)
        super().__init__("; ".join(self.messages))


def _read_json(path, label, errors):
    try:
        with open(path, encoding="utf-8") as handle:
            value = json.load(handle)
    except FileNotFoundError:
        errors.append("%s: file not found (%s)" % (label, path))
        return None
    except (OSError, ValueError) as exc:
        errors.append("%s: cannot read JSON: %s" % (label, exc))
        return None
    if not isinstance(value, dict):
        errors.append("%s: top level must be a JSON object" % label)
        return None
    return value


def _read_dir(directory, label, errors):
    """Return {file stem: parsed object} for every *.json in a directory."""
    if not os.path.isdir(directory):
        errors.append("%s: directory not found (%s)" % (label, directory))
        return {}
    result = {}
    for name in sorted(os.listdir(directory)):
        if not name.endswith(".json"):
            continue
        stem = name[: -len(".json")]
        value = _read_json(os.path.join(directory, name), "%s/%s" % (label, name), errors)
        if value is not None:
            result[stem] = value
    return result


def load(data_dir):
    """Return the data as a dict with keys budget, palette, templates, variations, shops."""
    if not os.path.isdir(data_dir):
        raise DataError(["data directory not found: %s" % data_dir])
    errors = []
    budget = _read_json(os.path.join(data_dir, "asset_budget.json"), "asset_budget.json", errors)
    palette = _read_json(
        os.path.join(data_dir, "palettes", "master.json"), "palettes/master.json", errors
    )
    templates = _read_dir(os.path.join(data_dir, "templates"), "templates", errors)
    variations = _read_dir(os.path.join(data_dir, "variations"), "variations", errors)
    shops = _read_dir(os.path.join(data_dir, "shops"), "shops", errors)
    animations = _read_dir(os.path.join(data_dir, "animations"), "animations", errors)
    if errors:
        raise DataError(errors)
    return {
        "budget": budget,
        "palette": palette,
        "templates": templates,
        "variations": variations,
        "shops": shops,
        "animations": animations,
    }
