"""The interface art: exact frames, nine-slice margins, a transparent focus centre and an opaque backdrop."""

import json
import unittest

from common import REAL_DATA

import build
import loader
import png

EXPECTED = {
    "panel": (32, 32, 10),
    "button_normal": (24, 24, 7),
    "button_hover": (24, 24, 7),
    "button_pressed": (24, 24, 7),
    "button_disabled": (24, 24, 7),
    "button_focus": (24, 24, 7),
}


class UiArtTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        data = loader.load(REAL_DATA)
        cls.outputs = build.build_all(data, {})
        cls.palette = set(data["palette"]["colours"])
        cls.index = json.loads(cls.outputs["ui/index.json"].decode("utf-8"))

    def decode(self, name):
        return png.decode_rgba(self.outputs["ui/%s.png" % name])

    def test_every_texture_is_listed_once(self):
        names = [entry["name"] for entry in self.index["textures"]]
        self.assertEqual(sorted(names), sorted(list(EXPECTED) + ["menu_backdrop"]))
        self.assertEqual(len(names), len(set(names)))

    def test_frames_are_the_named_size(self):
        for name, (width, height, margin) in EXPECTED.items():
            entry = next(item for item in self.index["textures"] if item["name"] == name)
            decoded_width, decoded_height, _ = self.decode(name)
            self.assertEqual((decoded_width, decoded_height), (width, height))
            self.assertEqual(entry["slice_margin"], margin)
            self.assertLess(margin * 2, width)

    def test_frames_use_only_palette_colours(self):
        for name in EXPECTED:
            _, _, pixels = self.decode(name)
            for offset in range(0, len(pixels), 4):
                if pixels[offset + 3] == 0:
                    continue
                colour = (pixels[offset] << 16) | (pixels[offset + 1] << 8) | pixels[offset + 2]
                self.assertIn(colour, self.palette, "%s has a colour outside the palette" % name)

    def test_focus_ring_has_a_transparent_centre(self):
        entry = next(item for item in self.index["textures"] if item["name"] == "button_focus")
        self.assertTrue(entry["transparent_center"])
        _, _, pixels = self.decode("button_focus")
        centre = (12 * 24 + 12) * 4
        self.assertEqual(pixels[centre + 3], 0)
        edge = (0 * 24 + 12) * 4
        self.assertEqual(pixels[edge + 3], 255)

    def test_backdrop_is_opaque_and_full_size(self):
        width, height, pixels = self.decode("menu_backdrop")
        self.assertEqual((width, height), (320, 180))
        self.assertEqual(set(pixels[3::4]), {255})
