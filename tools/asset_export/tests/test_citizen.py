"""The citizen body: one variant per skin tone, and shirts that hold no skin."""
import unittest

import common
import loader
import painters
import shading

TONE_COUNT = 6
SKIN_INDEXES = {shading.SKIN.light, shading.SKIN.mid, shading.SKIN.shade}
for tone in shading.SKIN_TONES:
    SKIN_INDEXES |= {tone.light, tone.mid, tone.shade}


class CitizenBodyTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.data = loader.load(common.REAL_DATA)
        cls.template = cls.data["templates"]["citizen"]
        cls.rows = cls.data["variations"]["citizen"]["variations"]

    def _rows(self, slot):
        return [row for row in self.rows if row["slot"] == slot]

    def _canvas(self, row):
        return painters.paint_canvas("citizen", self.template, row)

    def test_body_has_one_variant_per_skin_tone(self):
        body = self._rows("body")
        self.assertEqual(sorted(row["swap"] for row in body), list(range(TONE_COUNT)))
        self.assertTrue(all(row["style"] == 0 for row in body))
        for row in body:
            tone = shading.SKIN_TONES[row["swap"]]
            self.assertEqual(row["palette"], tone.mid, "%s palette is not its tone's mid" % row["name"])
            cells = self._canvas(row).colours()
            self.assertIn(tone.light, cells, "%s has no light skin" % row["name"])
            self.assertIn(tone.mid, cells, "%s has no mid skin" % row["name"])

    def test_body_is_the_back_most_layer(self):
        self.assertEqual(self.template["drawOrder"][0], "body")

    def test_shirt_layer_holds_no_skin_pixels(self):
        for row in self._rows("shirt"):
            found = self._canvas(row).colours() & SKIN_INDEXES
            self.assertEqual(found, set(), "%s has skin pixels %s" % (row["name"], sorted(found)))


    def test_legs_and_feet_are_the_body_tone_for_every_skin(self):
        for row in self._rows("body"):
            tone = shading.SKIN_TONES[row["swap"]]
            canvas = self._canvas(row)
            self.assertEqual(canvas.get(5, 18), tone.mid, "%s leg is not its tone" % row["name"])
            self.assertEqual(canvas.get(9, 18), tone.mid, "%s leg is not its tone" % row["name"])
            self.assertEqual(canvas.get(4, 21), tone.mid, "%s foot is not its tone" % row["name"])

    def _trousers(self, style):
        return [row for row in self._rows("trousers") if row["style"] == style]

    def test_shorts_leave_the_knees_to_the_body(self):
        for row in self._trousers(2):
            canvas = self._canvas(row)
            self.assertIsNotNone(canvas.get(5, 17), "%s has no thigh" % row["name"])
            self.assertIsNone(canvas.get(5, 19), "%s covers the knee" % row["name"])
            self.assertEqual(canvas.colours() & SKIN_INDEXES, set(), "%s has skin pixels" % row["name"])

    def test_long_trousers_cover_the_legs(self):
        for row in self._trousers(0):
            canvas = self._canvas(row)
            self.assertIsNotNone(canvas.get(5, 19), "%s leaves a knee bare" % row["name"])

    def test_sandals_hold_no_skin_pixels(self):
        for row in self._rows("shoes"):
            if row["style"] != 3:
                continue
            self.assertEqual(self._canvas(row).colours() & SKIN_INDEXES, set(), "%s has skin pixels" % row["name"])


if __name__ == "__main__":
    unittest.main()
