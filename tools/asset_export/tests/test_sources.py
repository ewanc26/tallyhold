"""Source PNG layers: used when present, checked strictly, and the PNG codec round-trips."""
import os

import common
import loader
import png
import sources


def _solid(width, height, rgba):
    return bytes(rgba) * (width * height)


class PngCodecTest(common.TempCase):
    def test_round_trip(self):
        pixels = bytes([1, 2, 3, 255, 0, 0, 0, 0, 9, 8, 7, 128, 255, 255, 255, 255])
        blob = png.encode_rgba(2, 2, pixels)
        self.assertEqual(png.decode_rgba(blob), (2, 2, pixels))

    def test_encoding_is_stable(self):
        pixels = _solid(4, 3, (10, 20, 30, 255))
        self.assertEqual(png.encode_rgba(4, 3, pixels), png.encode_rgba(4, 3, pixels))


class SourceLayerTest(common.TempCase):
    def _write_hat_sources(self, data_dir, width=16, height=24):
        folder = os.path.join(self.tmp, "source", "citizen", "hat")
        os.makedirs(folder)
        for style in range(8):
            name = "hat-%02d-0" % style
            blob = png.encode_rgba(width, height, _solid(width, height, (style * 30, 0, 0, 255)))
            with open(os.path.join(folder, name + ".png"), "wb") as handle:
                handle.write(blob)
        return os.path.join(self.tmp, "source")

    def test_slot_with_source_png_is_loaded(self):
        data = loader.load(common.REAL_DATA)
        source = self._write_hat_sources(common.REAL_DATA)
        found = sources.load(source, data)
        self.assertEqual(sorted(found), [("citizen", "hat")])
        self.assertEqual(len(found[("citizen", "hat")]), 8)

    def test_export_uses_source_pixels_for_that_slot(self):
        data_dir = self.copy_data()
        source = self._write_hat_sources(data_dir)
        _, out = self.export_to(data_dir, "run", source_dir=source)
        with open(os.path.join(out, "sprites", "layers", "citizen", "hat.png"), "rb") as handle:
            width, height, rgba = png.decode_rgba(handle.read())
        self.assertEqual((width, height), (16 * 8, 24))
        self.assertEqual(rgba[:4], bytes((0, 0, 0, 255)))  # style 0 is solid black
        self.assertEqual(rgba[16 * 4 * 1:16 * 4 * 1 + 4], bytes((30, 0, 0, 255)))  # style 1 frame

    def test_missing_variation_source_is_rejected(self):
        data = loader.load(common.REAL_DATA)
        source = self._write_hat_sources(common.REAL_DATA)
        os.remove(os.path.join(source, "citizen", "hat", "hat-03-0.png"))
        with self.assertRaises(loader.DataError) as ctx:
            sources.load(source, data)
        self.assertIn("no source PNG for variation 'hat-03-0'", "\n".join(ctx.exception.messages))

    def test_wrong_canvas_size_is_rejected(self):
        data = loader.load(common.REAL_DATA)
        source = self._write_hat_sources(common.REAL_DATA, width=8, height=24)
        with self.assertRaises(loader.DataError) as ctx:
            sources.load(source, data)
        self.assertIn("template canvas is 16x24", "\n".join(ctx.exception.messages))
