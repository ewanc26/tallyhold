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


if __name__ == "__main__":
    unittest.main()
