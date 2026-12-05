"""Load and validate data/audio/sfx.json. Standard library only.

Every problem found is reported with the sound's name and the field, one message
per problem, so a bad file says where to look. Numbers must be plain integers:
booleans and floats are rejected.
"""
import json
import re

SCHEMA_VERSION = 1
WAVES = ("sine", "triangle", "square", "noise")
REQUIRED_FIELDS = ("name", "wave", "startHz", "endHz", "durationMs", "volume", "attackMs", "decayMs")
OPTIONAL_FIELDS = ("notes",)
TOP_FIELDS = ("schemaVersion", "sounds")
NAME_PATTERN = re.compile(r"^[a-z][a-z0-9_]*$")

# Inclusive integer ranges for each numeric field.
RANGES = {
    "startHz": (20, 8000),
    "endHz": (20, 8000),
    "durationMs": (20, 2000),
    "volume": (0, 100),
    "attackMs": (0, 2000),
    "decayMs": (0, 2000),
    "notes": (1, 4),
}


class SfxDataError(Exception):
    """Raised with every problem found in the sound data. `messages` holds one string per problem."""

    def __init__(self, messages):
        self.messages = list(messages)
        super().__init__("\n".join(self.messages))


def is_int(value):
    # type() rather than isinstance(): bool is a subclass of int.
    return type(value) is int


def load(path):
    """Read and validate the file at path. Return the sounds, in file order, with defaults filled in."""
    try:
        with open(path, "r", encoding="utf-8") as handle:
            document = json.load(handle)
    except OSError as exc:
        raise SfxDataError(["cannot read %s: %s" % (path, exc.strerror)])
    except ValueError as exc:
        raise SfxDataError(["%s is not valid JSON: %s" % (path, exc)])
    return check(document)


def check(document):
    """Validate a parsed document. Return the normalised sounds, or raise SfxDataError."""
    if not isinstance(document, dict):
        raise SfxDataError(["sound data must be a JSON object"])
    errors = []
    for field in sorted(set(document) - set(TOP_FIELDS)):
        errors.append("unknown top-level field '%s'" % field)
    version = document.get("schemaVersion")
    if not is_int(version) or version != SCHEMA_VERSION:
        errors.append("field 'schemaVersion' must be the integer %d" % SCHEMA_VERSION)
    sounds = document.get("sounds")
    if not isinstance(sounds, list) or not sounds:
        errors.append("field 'sounds' must be a non-empty list")
        raise SfxDataError(errors)

    result = []
    seen = set()
    for index, sound in enumerate(sounds):
        if not isinstance(sound, dict):
            errors.append("sound #%d must be an object" % index)
            continue
        name = sound.get("name")
        label = "sound '%s'" % name if isinstance(name, str) else "sound #%d" % index
        if isinstance(name, str):
            if name in seen:
                errors.append("%s: duplicate name" % label)
            seen.add(name)
        problems = _check_sound(label, sound)
        errors.extend(problems)
        if not problems:
            result.append(_normalise(sound))
    if errors:
        raise SfxDataError(errors)
    return result


def _check_sound(label, sound):
    errors = []
    for field in REQUIRED_FIELDS:
        if field not in sound:
            errors.append("%s: missing field '%s'" % (label, field))
    for field in sorted(set(sound) - set(REQUIRED_FIELDS) - set(OPTIONAL_FIELDS)):
        errors.append("%s: unknown field '%s'" % (label, field))

    name = sound.get("name")
    if "name" in sound and (not isinstance(name, str) or not NAME_PATTERN.match(name)):
        errors.append("%s: field 'name' must be lowercase snake_case" % label)
    if "wave" in sound and not (isinstance(sound["wave"], str) and sound["wave"] in WAVES):
        errors.append("%s: field 'wave' must be one of %s" % (label, ", ".join(WAVES)))
    for field, (low, high) in RANGES.items():
        if field not in sound:
            continue
        value = sound[field]
        if not is_int(value) or not low <= value <= high:
            errors.append("%s: field '%s' must be an integer from %d to %d (got %r)"
                          % (label, field, low, high, value))

    ints = [sound.get(f) for f in ("attackMs", "decayMs", "durationMs")]
    if all(is_int(v) for v in ints) and ints[0] + ints[1] > ints[2]:
        errors.append("%s: attackMs + decayMs (%d) must not exceed durationMs (%d)"
                      % (label, ints[0] + ints[1], ints[2]))
    return errors


def _normalise(sound):
    result = {field: sound[field] for field in REQUIRED_FIELDS}
    result["notes"] = sound.get("notes", 1)
    return result
