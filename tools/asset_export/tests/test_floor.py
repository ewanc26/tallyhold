"""Floor backgrounds: the lobby template's floor slot is a full-width spread, with no transparent pixels."""
import json
import os
import unittest

import common  # noqa: F401  (puts the exporter on the path)
import painters
import shading


class FloorSpreadTest(unittest.TestCase):
    def setUp(self):
        with open(os.path.join(common.REAL_DATA, "templates", "lobby.json")) as f:
            self.tpl = json.load(f)
        with open(os.path.join(common.REAL_DATA, "variations", "lobby.json")) as f:
            rows = json.load(f)["variations"]
        self.rows = [r for r in rows if r["slot"] == "floor"]
        self.furniture = [r for r in rows if r["slot"] == "furniture"]

    def test_there_is_a_floor_for_every_style_and_swap(self):
        pairs = sorted((r["style"], r["swap"]) for r in self.rows)
        self.assertEqual(pairs, [(s, w) for s in range(4) for w in range(4)])

    def test_every_furniture_layer_has_every_style_and_swap(self):
        pairs = sorted((r["style"], r["swap"]) for r in self.furniture)
        self.assertEqual(pairs, [(s, w) for s in range(4) for w in range(4)])

    def test_furniture_layers_are_objects_on_a_see_through_layer(self):
        # Furniture is drawn over the background, so most of each layer is transparent, and the objects are outlined.
        for row in self.furniture:
            canvas = painters.paint_canvas("lobby", self.tpl, row)
            empty = sum(1 for cell in canvas.cells if cell is None)
            self.assertGreater(empty, canvas.width * canvas.height // 2, row["id"])
            self.assertTrue(any(cell == shading.OUTLINE for cell in canvas.cells), row["id"])

    def test_every_pixel_of_every_floor_is_painted(self):
        for row in self.rows:
            canvas = painters.paint_canvas("lobby", self.tpl, row)
            empty = sum(1 for cell in canvas.cells if cell is None)
            self.assertEqual(empty, 0, "%s leaves %d pixels transparent" % (row["id"], empty))


if __name__ == "__main__":
    unittest.main()
