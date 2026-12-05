"""Checks the animation clips in data/animations/ against the templates they animate.

A clip names the slots it animates (default: every slot), optionally the styles it covers,
its frames, fps and loop mode. A frame holds an integer shift for each slot (dx, dy), an
optional slot override, and an optional pose: the painter's frame number for a slot whose
template declares `poses`. Every problem found is appended to errors.
"""
import re

LOOPS = ("loop", "ping_pong", "once")
CLIP_KEYS = {"name", "fps", "loop", "frames", "slots", "styles"}
FRAME_KEYS = {"dx", "dy", "pose", "slots"}
NAME = re.compile(r"^[a-z][a-z0-9_]*$")
MAX_SHIFT = 2
MAX_FPS = 30
MIN_FRAMES = 2
MAX_FRAMES = 8
MAX_POSES = 8


def _int(value):
    return isinstance(value, int) and not isinstance(value, bool)


def _shift_ok(value):
    return (isinstance(value, list) and len(value) == 2
            and all(_int(v) and abs(v) <= MAX_SHIFT for v in value))


def slot_poses(tpl):
    """{slot id: poses} for a template. A slot without `poses` has one pose."""
    result = {}
    for slot in tpl.get("slots") or []:
        if isinstance(slot, dict) and "id" in slot:
            result[slot["id"]] = slot.get("poses", 1)
    return result


def _check_poses(where, tpl, errors):
    for slot in tpl.get("slots") or []:
        if not isinstance(slot, dict) or "poses" not in slot:
            continue
        poses = slot["poses"]
        if not _int(poses) or not 1 <= poses <= MAX_POSES:
            errors.append("%s: slot '%s' poses must be a whole number from 1 to %d"
                          % (where, slot.get("id"), MAX_POSES))


def _check_frame(where, index, frame, clip_slots, poses, errors):
    label = "%s frame %d" % (where, index)
    if not isinstance(frame, dict):
        errors.append("%s must be an object" % label)
        return
    for key in sorted(set(frame) - FRAME_KEYS):
        errors.append("%s has unknown key '%s'" % (label, key))
    for key in ("dx", "dy"):
        if key in frame and not (_int(frame[key]) and abs(frame[key]) <= MAX_SHIFT):
            errors.append("%s has %s %r: a shift must be a whole number from -%d to %d"
                          % (label, key, frame[key], MAX_SHIFT, MAX_SHIFT))
    if "pose" in frame:
        pose = frame["pose"]
        if not _int(pose) or pose < 0:
            errors.append("%s has pose %r: a pose must be a whole number from 0" % (label, pose))
        else:
            limit = min(poses[sid] for sid in clip_slots)
            if pose >= limit:
                errors.append("%s has pose %d, but its slots have %d pose(s)" % (label, pose, limit))
    overrides = frame.get("slots", {})
    if not isinstance(overrides, dict):
        errors.append("%s: slots must map slot ids to [dx, dy]" % label)
        return
    for sid in sorted(overrides):
        if sid not in clip_slots:
            errors.append("%s overrides slot '%s', which the clip does not animate" % (label, sid))
        elif not _shift_ok(overrides[sid]):
            errors.append("%s has an override for '%s' that is not [dx, dy] of whole numbers "
                          "from -%d to %d" % (label, sid, MAX_SHIFT, MAX_SHIFT))


def _clip_slots(where, clip, tpl, errors):
    """The slot ids a clip animates, in template order, or None if the list is bad."""
    template_ids = [s["id"] for s in tpl.get("slots") or [] if isinstance(s, dict) and "id" in s]
    chosen = clip.get("slots")
    if chosen is None:
        return template_ids
    if not isinstance(chosen, list) or not chosen or len(set(chosen)) != len(chosen):
        errors.append("%s: slots must be a non-empty list of distinct slot ids" % where)
        return None
    unknown = [sid for sid in chosen if sid not in template_ids]
    if unknown:
        errors.append("%s names unknown slot(s) %s" % (where, ", ".join(map(str, unknown))))
        return None
    return [sid for sid in template_ids if sid in chosen]


def _check_styles(where, clip, slots, tpl, errors):
    styles = clip.get("styles")
    if styles is None:
        return
    if not isinstance(styles, list) or not styles or len(set(styles)) != len(styles):
        errors.append("%s: styles must be a non-empty list of distinct whole numbers" % where)
        return
    template_slots = {s["id"]: s for s in tpl.get("slots") or [] if isinstance(s, dict) and "id" in s}
    for style in styles:
        if not _int(style) or style < 0:
            errors.append("%s has style %r: a style must be a whole number from 0" % (where, style))
            continue
        for sid in slots:
            if style >= template_slots[sid].get("styles", 0):
                errors.append("%s has style %d, but slot '%s' has %d style(s)"
                              % (where, style, sid, template_slots[sid].get("styles", 0)))


def _check_clip(stem, clip, tpl, errors):
    name = clip.get("name")
    where = "animations/%s.json clip %r" % (stem, name)
    for key in sorted(set(clip) - CLIP_KEYS):
        errors.append("%s has unknown key '%s'" % (where, key))
    if not isinstance(name, str) or not NAME.match(name):
        errors.append("%s: name must be lower case letters, digits and underscores" % where)
    fps = clip.get("fps")
    if not _int(fps) or not 1 <= fps <= MAX_FPS:
        errors.append("%s: fps must be a whole number from 1 to %d" % (where, MAX_FPS))
    if clip.get("loop") not in LOOPS:
        errors.append("%s: loop must be one of %s" % (where, ", ".join(LOOPS)))
    frames = clip.get("frames")
    if not isinstance(frames, list) or not MIN_FRAMES <= len(frames) <= MAX_FRAMES:
        errors.append("%s: frames must be a list of %d to %d frames"
                      % (where, MIN_FRAMES, MAX_FRAMES))
        frames = []
    clip_slots = _clip_slots(where, clip, tpl, errors)
    if clip_slots is None:
        return
    _check_styles(where, clip, clip_slots, tpl, errors)
    poses = slot_poses(tpl)
    for index, frame in enumerate(frames):
        _check_frame(where, index, frame, clip_slots, poses, errors)


def _check_file(stem, doc, tpl, errors):
    where = "animations/%s.json" % stem
    if doc.get("template") != stem:
        errors.append("%s: template must equal the file name" % where)
    if doc.get("schemaVersion") != 1:
        errors.append("%s: schemaVersion must be 1" % where)
    clips = doc.get("clips")
    if not isinstance(clips, list) or not clips:
        errors.append("%s: clips must be a non-empty list" % where)
        return
    names = set()
    for clip in clips:
        if not isinstance(clip, dict):
            errors.append("%s: every clip must be an object" % where)
            continue
        if clip.get("name") in names:
            errors.append("%s: duplicate clip name '%s'" % (where, clip.get("name")))
        names.add(clip.get("name"))
        _check_clip(stem, clip, tpl, errors)


def check(animations, templates, errors):
    """Check every clip file. Templates without a file have no clips, which is allowed."""
    for stem in sorted(templates):
        _check_poses("templates/%s.json" % stem, templates[stem], errors)
    for stem in sorted(animations):
        if stem not in templates:
            errors.append("animations/%s.json has no matching template" % stem)
            continue
        _check_file(stem, animations[stem], templates[stem], errors)
