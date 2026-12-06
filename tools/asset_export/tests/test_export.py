"""Determinism and variant count for the real data."""
import common
import loader
import validate


class ExportDeterminismTest(common.TempCase):
    def test_two_runs_give_identical_bytes(self):
        data_dir = self.copy_data()
        _, first = self.export_to(data_dir, "run_a")
        _, second = self.export_to(data_dir, "run_b")
        a, b = common.read_tree(first), common.read_tree(second)
        self.assertEqual(sorted(a), sorted(b))
        for path in a:
            self.assertEqual(a[path], b[path], "differs: %s" % path)

    def test_outputs_cover_every_template_and_palette(self):
        data_dir = self.copy_data()
        _, out = self.export_to(data_dir, "run")
        files = common.read_tree(out)
        for name in ("citizen", "furniture", "shop", "office", "home", "lobby", "amenity"):
            self.assertIn("sprites/%s_atlas.png" % name, files)
            self.assertIn("sprites/%s_atlas.json" % name, files)
        self.assertIn("palettes/master.png", files)
        self.assertIn("palettes/master.json", files)


class VariantCountTest(common.TempCase):
    def test_real_data_has_expected_variant_count(self):
        data = loader.load(common.REAL_DATA)
        summary = validate.check(data)
        # citizen 100, furniture 69, shop 12 x 7 types, office 48, home 48, lobby 34, amenity 72; lobby includes 16 floor spreads and 16 furniture layers
        self.assertEqual(summary["templates"], 7)
        self.assertEqual(summary["variants"], 487)
        self.assertEqual(summary["per_template"]["citizen"], 100)
        self.assertEqual(summary["per_template"]["shop"], 84)

    def test_counts_match_the_budget_file(self):
        data = loader.load(common.REAL_DATA)
        budget = data["budget"]
        summary = validate.check(data)
        self.assertGreaterEqual(summary["variants"], budget["variants"]["min"])
        self.assertLessEqual(summary["variants"], budget["variants"]["max"])
