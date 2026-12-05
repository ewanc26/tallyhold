"""Validation must reject broken data, with a message that names the problem."""
import contextlib
import io
import json
import os

import common
import export
import loader


def _edit_json(path, change):
    with open(path, encoding="utf-8") as handle:
        value = json.load(handle)
    change(value)
    with open(path, "w", encoding="utf-8") as handle:
        json.dump(value, handle, indent=2)


class BrokenDataTest(common.TempCase):
    def _expect_rejected(self, data_dir, fragment):
        with self.assertRaises(loader.DataError) as ctx:
            export.run(data_dir, os.path.join(self.tmp, "out"),
                       os.path.join(self.tmp, "no-source"))
        joined = "\n".join(ctx.exception.messages)
        self.assertIn(fragment, joined)

    def test_palette_index_outside_master_palette(self):
        data_dir = self.copy_data()

        def change(value):
            value["variations"][0]["palette"] = 99

        _edit_json(os.path.join(data_dir, "variations", "citizen.json"), change)
        self._expect_rejected(data_dir, "palette index 99")

    def test_slot_left_without_variations(self):
        data_dir = self.copy_data()
        _edit_json(os.path.join(data_dir, "variations", "citizen.json"),
                   lambda v: v.__setitem__("variations", [r for r in v["variations"] if r["slot"] != "hat"]))
        self._expect_rejected(data_dir, "slot 'hat' has no variations")

    def test_draw_order_must_name_every_slot(self):
        data_dir = self.copy_data()
        _edit_json(os.path.join(data_dir, "templates", "citizen.json"),
                   lambda v: v.__setitem__("drawOrder", ["hat", "hair", "glasses", "shirt", "trousers"]))
        self._expect_rejected(data_dir, "drawOrder must list every slot id exactly once")

    def test_canvas_size_must_be_positive(self):
        data_dir = self.copy_data()
        _edit_json(os.path.join(data_dir, "templates", "citizen.json"),
                   lambda v: v["canvas"].__setitem__("width", 0))
        self._expect_rejected(data_dir, "canvas width and height must be positive")

    def test_variant_count_outside_budget(self):
        data_dir = self.copy_data()
        _edit_json(os.path.join(data_dir, "asset_budget.json"),
                   lambda v: v["variants"].__setitem__("max", 100))
        self._expect_rejected(data_dir, "variant count 455 is outside the budget")

    def test_cli_exits_nonzero_for_broken_data(self):
        data_dir = self.copy_data()
        _edit_json(os.path.join(data_dir, "variations", "citizen.json"),
                   lambda v: v.__setitem__("variations", []))
        errors = io.StringIO()
        with contextlib.redirect_stderr(errors):
            status = export.main(["--data", data_dir, "--out", os.path.join(self.tmp, "out"),
                                  "--source", os.path.join(self.tmp, "none")])
        self.assertEqual(status, 1)
        self.assertIn("error:", errors.getvalue())

    def test_shopfront_width_outside_two_to_four_is_rejected(self):
        for bad in (1, 5):
            with self.subTest(cells=bad):
                data_dir = self.copy_data("data%d" % bad)

                def change(value, bad=bad):
                    value["variations"][0]["cells"] = bad

                _edit_json(os.path.join(data_dir, "variations", "shop.json"), change)
                self._expect_rejected(data_dir, "a shopfront width must be a whole number from 2 to 4")

    def test_shop_type_with_mixed_frontage_widths_is_rejected(self):
        data_dir = self.copy_data()

        def change(value):
            for row in value["variations"]:
                if row["shop"] == "cafe" and row["slot"] == "awning" and row["swap"] == 0:
                    row["cells"] = 2

        _edit_json(os.path.join(data_dir, "variations", "shop.json"), change)
        self._expect_rejected(data_dir, "shop 'cafe' mixes frontage widths")

    def test_frontage_width_on_a_non_shop_template_is_rejected(self):
        data_dir = self.copy_data()
        _edit_json(os.path.join(data_dir, "variations", "lobby.json"),
                   lambda v: v["variations"][0].__setitem__("cells", 2))
        self._expect_rejected(data_dir, "only shop templates have a frontage")
