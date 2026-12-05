"""Animation clips: the real clip data, its validation, frame strips and the index."""
import copy
import json
import os
import unittest

import common
import anim_check  # noqa: E402  (common puts the exporter on sys.path)
import build  # noqa: E402
import loader  # noqa: E402
import painters  # noqa: E402
import png  # noqa: E402
import validate  # noqa: E402
from loader import DataError  # noqa: E402

INDEX = os.path.join("animations", "index.json")
EXPECTED = {
    "amenity.fountain_water": (3, 4),
    "citizen.idle": (2, 2),
    "citizen.walk": (4, 10),
    "lobby.car_moving": (2, 4),
    "lobby.doors_close": (3, 8),
    "lobby.doors_open": (3, 8),
}


def _clip(data, template, name):
    for clip in data["animations"][template]["clips"]:
        if clip["name"] == name:
            return clip
    raise KeyError("%s.%s" % (template, name))


def _is_rest(frame):
    return not (frame.get("dx") or frame.get("dy") or frame.get("slots")
                or frame.get("pose", 0))


def _read(path):
    with open(path, "rb") as handle:
        return handle.read()


def _rgb(colour):
    return ((colour >> 16) & 0xFF, (colour >> 8) & 0xFF, colour & 0xFF)


def _crop(pixels, total_width, x0, y0, w, h):
    """The RGBA bytes of the w by h block at (x0, y0) in an image total_width cells wide."""
    row = total_width * 4
    return b"".join(pixels[(y0 + r) * row + x0 * 4:(y0 + r) * row + (x0 + w) * 4] for r in range(h))


class RealClipDataTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.data = loader.load(common.REAL_DATA)

    def test_real_data_validates(self):
        validate.check(self.data)

    def test_citizen_idle_is_two_frames_about_500ms_each(self):
        clip = _clip(self.data, "citizen", "idle")
        self.assertEqual(len(clip["frames"]), 2)
        self.assertEqual(clip["fps"], 2)
        self.assertEqual(clip["loop"], "loop")
        self.assertEqual(1000 // clip["fps"], 500)

    def test_citizen_walk_is_four_frames_at_ten_fps_looping(self):
        clip = _clip(self.data, "citizen", "walk")
        self.assertEqual((len(clip["frames"]), clip["fps"], clip["loop"]), (4, 10, "loop"))

    def test_lobby_doors_run_once_through_three_poses(self):
        opened = _clip(self.data, "lobby", "doors_open")
        closed = _clip(self.data, "lobby", "doors_close")
        self.assertEqual([f["pose"] for f in opened["frames"]], [0, 1, 2])
        self.assertEqual([f["pose"] for f in closed["frames"]], [2, 1, 0])
        self.assertEqual(opened["loop"], "once")
        self.assertEqual(closed["loop"], "once")

    def test_fountain_has_between_two_and_four_frames(self):
        clip = _clip(self.data, "amenity", "fountain_water")
        self.assertTrue(2 <= len(clip["frames"]) <= 4)
        self.assertEqual(clip["styles"], [2])


class ClipValidationTest(unittest.TestCase):
    """Each case edits a copy of the real data and expects one matching error."""

    def setUp(self):
        self.real = loader.load(common.REAL_DATA)

    def errors_for(self, mutate):
        animations = copy.deepcopy(self.real["animations"])
        templates = self.real["templates"]
        mutate(animations, templates)
        errors = []
        anim_check.check(animations, templates, errors)
        return errors

    def assert_error(self, mutate, fragment):
        errors = self.errors_for(mutate)
        self.assertTrue(any(fragment in e for e in errors),
                        "no error containing %r in %r" % (fragment, errors))

    def clip(self, animations, name="idle"):
        return _clip({"animations": animations}, "citizen", name)

    def test_fps_must_be_a_positive_whole_number(self):
        for bad in (0, 2.5, True, 31):
            self.assert_error(lambda a, t, b=bad: a["citizen"]["clips"][0].update(fps=b), "fps")

    def test_loop_must_be_a_known_mode(self):
        self.assert_error(lambda a, t: a["citizen"]["clips"][0].update(loop="bounce"), "loop")

    def test_frame_count_is_bounded(self):
        self.assert_error(lambda a, t: a["citizen"]["clips"][0].update(frames=[{}]), "frames")
        self.assert_error(lambda a, t: a["citizen"]["clips"][0].update(frames=[{}] * 9), "frames")

    def test_unknown_slot_is_rejected(self):
        self.assert_error(
            lambda a, t: a["citizen"]["clips"][0].update(slots=["hairpiece"]), "unknown slot")

    def test_pose_beyond_the_slot_poses_is_rejected(self):
        self.assert_error(
            lambda a, t: a["lobby"]["clips"][0]["frames"].append({"pose": 3}), "pose 3")

    def test_shift_out_of_range_is_rejected(self):
        self.assert_error(
            lambda a, t: a["citizen"]["clips"][0]["frames"].append({"dy": 3}), "shift")

    def test_override_for_a_slot_not_in_the_clip_is_rejected(self):
        self.assert_error(
            lambda a, t: a["lobby"]["clips"][0]["frames"][0].update(slots={"shaft": [0, 1]}),
            "does not animate")

    def test_unknown_keys_are_rejected(self):
        self.assert_error(lambda a, t: a["citizen"]["clips"][0].update(speed=2), "unknown key")
        self.assert_error(
            lambda a, t: a["citizen"]["clips"][0]["frames"][0].update(rotate=1), "unknown key")

    def test_style_outside_the_slot_is_rejected(self):
        self.assert_error(
            lambda a, t: a["amenity"]["clips"][0].update(styles=[99]), "style 99")

    def test_duplicate_clip_names_are_rejected(self):
        self.assert_error(
            lambda a, t: a["citizen"]["clips"].append(self.clip(a)), "duplicate clip name")

    def test_clip_file_needs_a_template(self):
        self.assert_error(
            lambda a, t: a.update(ghost={"schemaVersion": 1, "template": "ghost", "clips": []}),
            "no matching template")

    def test_template_poses_must_be_a_whole_number_from_one(self):
        self.assert_error(
            lambda a, t: t["lobby"]["slots"][2].update(poses=0), "poses")


class AnimationOutputTest(common.TempCase):
    @classmethod
    def setUpClass(cls):
        cls.data = loader.load(common.REAL_DATA)

    def export_index(self, name):
        _, out = self.export_to(self.copy_data(name), "out_" + name)
        return out

    def load_index(self, out):
        with open(os.path.join(out, INDEX), encoding="utf-8") as handle:
            return json.load(handle)

    def test_index_names_every_clip_with_its_frames_and_fps(self):
        index = self.load_index(self.export_index("data_a"))
        self.assertEqual(index["schemaVersion"], 1)
        found = {clip["id"]: (clip["frames"], clip["fps"]) for clip in index["clips"]}
        self.assertEqual(found, EXPECTED)

    def test_strips_are_one_row_per_variation_and_one_cell_per_frame(self):
        out = self.export_index("data_b")
        for clip in self.load_index(out)["clips"]:
            for strip in clip["strips"]:
                width, height, _ = png.decode_rgba(
                    _read(os.path.join(out, "animations", strip["file"])))
                self.assertEqual(width, clip["frames"] * clip["frameWidth"], clip["id"])
                self.assertEqual(height, len(strip["variations"]) * clip["frameHeight"], clip["id"])

    def test_frame_size_is_the_static_sprite_size(self):
        for clip in self.load_index(self.export_index("data_c"))["clips"]:
            canvas = self.data["templates"][clip["template"]]["canvas"]
            self.assertEqual((clip["frameWidth"], clip["frameHeight"]),
                             (canvas["width"], canvas["height"]), clip["id"])

    def test_rest_frame_equals_the_static_layer(self):
        # A clip whose first frame is the rest pose must start on the static layer's pixels.
        out = self.export_index("data_d")
        checked = 0
        for clip in self.load_index(out)["clips"]:
            data_clip = _clip(self.data, clip["template"], clip["name"])
            if not _is_rest(data_clip["frames"][0]):
                continue
            checked += 1
            w, h = clip["frameWidth"], clip["frameHeight"]
            for strip in clip["strips"]:
                slot = strip["slot"]
                rows = [r["id"] for r in self.data["variations"][clip["template"]]["variations"]
                        if r["slot"] == slot]
                _, _, static = png.decode_rgba(_read(os.path.join(
                    out, "sprites", "layers", clip["template"], slot + ".png")))
                _, _, anim = png.decode_rgba(_read(os.path.join(out, "animations", strip["file"])))
                for k, vid in enumerate(strip["variations"]):
                    rest = _crop(anim, clip["frames"] * w, 0, k * h, w, h)
                    layer = _crop(static, len(rows) * w, rows.index(vid) * w, 0, w, h)
                    self.assertEqual(rest, layer, "%s %s %s" % (clip["id"], slot, vid))
        self.assertGreaterEqual(checked, 4)

    def test_strips_are_listed_back_to_front(self):
        # Godot draws strips in list order, so each clip's strips must follow the template's draw order.
        for clip in self.load_index(self.export_index("data_f"))["clips"]:
            tpl = self.data["templates"][clip["template"]]
            order = tpl.get("drawOrder") or [slot["id"] for slot in tpl["slots"]]
            listed = [strip["slot"] for strip in clip["strips"]]
            self.assertEqual(listed, [sid for sid in order if sid in listed], clip["id"])

    def test_index_bytes_are_identical_across_runs(self):
        first = _read(os.path.join(self.export_index("run_1"), INDEX))
        second = _read(os.path.join(self.export_index("run_2"), INDEX))
        self.assertEqual(first, second)

    def test_frames_add_no_colour_to_the_static_sprite(self):
        # A frame may move or re-shape pixels, but every colour it uses must already be in its
        # variation's static sprite, which is drawn from the master palette.
        palette = self.data["palette"]["colours"]
        rgb = {}
        for template, tpl in self.data["templates"].items():
            for row in self.data["variations"][template]["variations"]:
                painted = painters.paint_canvas(template, tpl, row).colours()
                rgb[row["id"]] = {_rgb(palette[i]) for i in painted}
        out = self.export_index("data_e")
        for clip in self.load_index(out)["clips"]:
            frame = clip["frameWidth"] * clip["frameHeight"] * 4
            for strip in clip["strips"]:
                _, _, pixels = png.decode_rgba(_read(os.path.join(out, "animations", strip["file"])))
                row_bytes = frame * clip["frames"]
                for k, vid in enumerate(strip["variations"]):
                    block = pixels[k * row_bytes:(k + 1) * row_bytes]
                    colours = set()
                    for i in range(0, len(block), 4):
                        if block[i + 3]:
                            colours.add((block[i], block[i + 1], block[i + 2]))
                    self.assertTrue(colours <= rgb[vid], "%s %s" % (clip["id"], vid))


class LostCellTest(unittest.TestCase):
    def test_a_shift_that_drops_opaque_cells_fails_the_build(self):
        data = loader.load(common.REAL_DATA)
        data["animations"]["citizen"]["clips"][0]["frames"][1] = {"dy": -1}
        with self.assertRaises(DataError) as caught:
            build.build_all(data, {})
        self.assertIn("loses", " ".join(caught.exception.messages))


if __name__ == "__main__":
    unittest.main()
