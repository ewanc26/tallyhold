"""Checks that drawn sprites read as objects, not bars: outlines, colour counts and palette use.

Thresholds are fixed here so a regression to flat bars fails. Hat style 0 and glasses style 0
are "none" and are empty on purpose, so they are not checked.
"""
import unittest

import common
import loader
import painters
import shading

MIN_COLOURS = 4  # distinct master palette entries in a drawn layer or shopfront
MAX_COLOURS = 20  # no variation may use more; the busiest (bookshop and clothing goods) reach 19, most use 4 to 6
SHOP_LAYERS = ("awning", "sign", "goods", "counter")  # lighting is a pale glow, not outlined
NONE_STYLES = {"hat": 0, "glasses": 0}


def _rows(data, template, slot):
    return [row for row in data["variations"][template]["variations"] if row["slot"] == slot]


class DrawnSpriteTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.data = loader.load(common.REAL_DATA)
        cls.size = len(cls.data["palette"]["colours"])

    def canvas(self, template, row):
        return painters.paint_canvas(template, self.data["templates"][template], row)

    def assert_reads(self, template, row):
        canvas = self.canvas(template, row)
        colours = canvas.colours()
        where = "%s %s style %d" % (template, row["slot"], row["style"])
        self.assertIn(shading.OUTLINE, colours, "no outline pixel: " + where)
        self.assertGreaterEqual(len(colours), MIN_COLOURS, "too few colours: " + where)

    def test_citizen_layers_are_outlined_and_coloured(self):
        for slot in ("body", "shirt", "trousers", "shoes", "hair", "hat"):
            for row in _rows(self.data, "citizen", slot):
                if NONE_STYLES.get(slot) == row["style"]:
                    continue
                self.assert_reads("citizen", row)

    def test_shop_layers_are_outlined_and_coloured(self):
        for slot in SHOP_LAYERS:
            for row in _rows(self.data, "shop", slot):
                self.assert_reads("shop", row)

    def test_furniture_and_rooms_are_outlined_and_coloured(self):
        for template, slots in (
                ("furniture", ("desk", "bed", "sofa", "plant", "television", "appliance")),
                ("office", ("desk_bay", "decor", "signage")),
                ("home", ("bed", "decor", "personal")),
                ("amenity", ("gym_equipment", "park_fixture", "lounge_fixture"))):
            for slot in slots:
                for row in _rows(self.data, template, slot):
                    self.assert_reads(template, row)

    def test_no_variation_uses_more_than_the_colour_cap(self):
        for template in ("citizen", "furniture", "shop", "office", "home", "lobby", "amenity"):
            for row in self.data["variations"][template]["variations"]:
                count = len(self.canvas(template, row).colours())
                self.assertLessEqual(count, MAX_COLOURS, "%s has %d colours" % (row["id"], count))

    def test_environment_tiles_are_not_outlined(self):
        for row in _rows(self.data, "lobby", "background"):
            self.assertNotIn(shading.OUTLINE, self.canvas("lobby", row).colours(),
                             "background %d has an outline" % row["style"])

    def test_every_pixel_uses_a_master_palette_entry(self):
        for template in ("citizen", "furniture", "shop", "office", "home", "lobby", "amenity"):
            for row in self.data["variations"][template]["variations"]:
                for cell in self.canvas(template, row).colours():
                    self.assertTrue(0 <= cell < self.size, "%s %s: index %r" % (
                        template, row["slot"], cell))
        self.assertNotEqual(self.data["palette"]["colours"][shading.OUTLINE], 0)

    def test_shopfronts_differ_pairwise(self):
        """The original complaint: the seven shop types looked identical."""
        rows = self.data["variations"]["shop"]["variations"]
        fronts = {}
        for shop in sorted({row["shop"] for row in rows}):
            cells = [None] * (64 * 48)
            for slot in ("awning", "sign", "goods", "counter", "lighting"):
                row = next(r for r in rows if r["shop"] == shop and r["slot"] == slot
                           and r["style"] == 0 and r["swap"] == 0)
                layer = self.canvas("shop", row)
                for i, value in enumerate(layer.cells):
                    if value is not None:
                        cells[i] = value
            fronts[shop] = tuple(cells)
        names = sorted(fronts)
        self.assertEqual(len(names), 7)
        for i, a in enumerate(names):
            for b in names[i + 1:]:
                self.assertNotEqual(fronts[a], fronts[b], "%s and %s look the same" % (a, b))


    def _row(self, rows, slot, style):
        return next(r for r in rows if r["slot"] == slot and r["style"] == style and r["swap"] == 0)

    def _brightness(self, index):
        r, g, b = (self.data["palette"]["colours"][index] >> s & 0xFF for s in (16, 8, 0))
        return r + g + b

    def test_mirror_is_a_framed_rectangle_with_a_lighter_glass(self):
        """Brief 5.6: the home mirror must not read as a balloon: opaque corners, a lit glass."""
        rows = self.data["variations"]["home"]["variations"]
        canvas = self.canvas("home", self._row(rows, "decor", 2))
        for x, y in ((44, 8), (51, 8), (44, 17), (51, 17)):
            self.assertIsNotNone(canvas.get(x, y), "mirror corner %d,%d is empty" % (x, y))
        glass, frame = canvas.get(50, 10), canvas.get(44, 12)
        self.assertEqual(glass, shading.GLASS.highlight)
        self.assertGreater(self._brightness(glass), self._brightness(frame))

    def test_gym_bike_and_rower_span_their_frames(self):
        rows = self.data["variations"]["amenity"]["variations"]
        for style in (3, 4):
            canvas = self.canvas("amenity", self._row(rows, "gym_equipment", style))
            xs = [i % canvas.width for i, cell in enumerate(canvas.cells) if cell is not None]
            self.assertGreaterEqual(max(xs) - min(xs) + 1, 14,
                                    "gym style %d is narrower than 14 cells" % style)

    def test_fountain_jet_rises_above_the_basin(self):
        rows = self.data["variations"]["amenity"]["variations"]
        canvas = self.canvas("amenity", self._row(rows, "park_fixture", 2))
        jet = [y for y in range(canvas.height) if canvas.get(34, y) == shading.GLASS.light]
        self.assertTrue(jet and min(jet) < 36, "fountain has no jet above its pedestal")

    def test_narrow_shopfronts_are_transparent_beyond_their_width(self):
        """A 2 or 3 cell front is drawn from the left edge: every layer is empty past it, and
        the awning ends exactly at the frontage edge, so the drawn width matches cells."""
        rows = self.data["variations"]["shop"]["variations"]
        narrow = [r for r in rows if r.get("cells", 4) < 4]
        self.assertTrue(narrow)
        for row in narrow:
            width = row["cells"] * 16
            where = "%s %s cells %d" % (row["shop"], row["slot"], row["cells"])
            canvas = self.canvas("shop", row)
            for y in range(canvas.height):
                for x in range(width, canvas.width):
                    self.assertIsNone(canvas.get(x, y), "%s: pixel %d,%d drawn past the front"
                                      % (where, x, y))
            if row["slot"] == "awning":
                self.assertIsNotNone(canvas.get(width - 1, 0), where + ": awning stops short")


if __name__ == "__main__":
    unittest.main()
