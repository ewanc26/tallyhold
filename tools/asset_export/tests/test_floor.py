"""Floor backgrounds: the lobby template's floor slot is a full-width spread, with no transparent pixels."""
import json
import os
import unittest

import common  # noqa: F401  (puts the exporter on the path)
import painters


class FloorSpreadTest(unittest.TestCase):
    def setUp(self):
        with open(os.path.join(common.REAL_DATA, "templates", "lobby.json")) as f:
            self.tpl = json.load(f)
        with open(os.path.join(common.REAL_DATA, "variations", "lobby.json")) as f:
            rows = json.load(f)["variations"]
        self.rows = [r for r in rows if r["slot"] == "floor"]

    def test_there_is_a_floor_for_every_style_and_swap(self):
        pairs = sorted((r["style"], r["swap"]) for r in self.rows)
        self.assertEqual(pairs, [(s, w) for s in range(4) for w in range(4)])

    def test_every_pixel_of_every_floor_is_painted(self):
        for row in self.rows:
            canvas = painters.paint_canvas("lobby", self.tpl, row)
            empty = sum(1 for cell in canvas.cells if cell is None)
            self.assertEqual(empty, 0, "%s leaves %d pixels transparent" % (row["id"], empty))


if __name__ == "__main__":
    unittest.main()
