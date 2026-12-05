"""The exported WAV files and index: header, duration, peak, determinism and index coverage."""
import json
import os
import struct
import wave

import common
import export_sfx
import sfx_data
import sfx_synth


def read_wav(path):
    with wave.open(path, "rb") as handle:
        frames = handle.getnframes()
        samples = struct.unpack("<%dh" % frames, handle.readframes(frames))
        return {"channels": handle.getnchannels(), "width": handle.getsampwidth(),
                "rate": handle.getframerate(), "frames": frames, "samples": samples}


class ExportedFilesTest(common.TempCase):
    def setUp(self):
        super().setUp()
        self.out = self.export_to(common.REAL_DATA, "run")
        self.data = {sound["name"]: sound for sound in sfx_data.load(common.REAL_DATA)}

    def test_every_sound_has_a_wav_file(self):
        for name in common.REQUIRED_NAMES:
            self.assertTrue(os.path.isfile(os.path.join(self.out, name + ".wav")), name)

    def test_wav_format_is_16_bit_mono_at_22050(self):
        for name in self.data:
            wav = read_wav(os.path.join(self.out, name + ".wav"))
            self.assertEqual((wav["channels"], wav["width"], wav["rate"]), (1, 2, 22050), name)

    def test_header_duration_matches_the_data(self):
        for name, sound in self.data.items():
            wav = read_wav(os.path.join(self.out, name + ".wav"))
            self.assertEqual(wav["frames"], sound["durationMs"] * 22050 // 1000, name)
            header_ms = wav["frames"] * 1000 / 22050
            self.assertLess(abs(header_ms - sound["durationMs"]), 1, name)

    def test_peak_is_at_most_eight_tenths_of_full_scale(self):
        for name in self.data:
            wav = read_wav(os.path.join(self.out, name + ".wav"))
            self.assertLessEqual(max(abs(s) for s in wav["samples"]), 26213, name)

    def test_full_volume_square_hits_the_peak_limit_and_no_more(self):
        document = common.base_document(common.base_sound(wave="square", volume=100,
                                                          durationMs=50, attackMs=0, decayMs=0))
        path = self.write_json(document)
        out = self.export_to(path, "loud")
        samples = read_wav(os.path.join(out, "probe.wav"))["samples"]
        self.assertEqual(max(abs(s) for s in samples), 26213)

    def test_zero_volume_is_silent(self):
        sound = sfx_synth.render(common.normal(volume=0))
        self.assertEqual(set(sound), {0})

    def test_every_wave_shape_renders_and_stays_in_range(self):
        for wave_name in ("sine", "triangle", "square", "noise"):
            samples = sfx_synth.render(common.normal(wave=wave_name, volume=100, durationMs=80,
                                                        attackMs=0, decayMs=0, endHz=880))
            self.assertEqual(len(samples), 80 * 22050 // 1000, wave_name)
            self.assertTrue(any(s != 0 for s in samples), wave_name)
            self.assertLessEqual(max(abs(s) for s in samples), 26213, wave_name)

    def test_notes_two_holds_the_start_then_the_end_pitch(self):
        # Count zero crossings in each half: a sine at 440 Hz has about 2 per 1/440 s.
        sound = common.base_sound(notes=2, startHz=400, endHz=800, durationMs=400, attackMs=0, decayMs=0)
        samples = sfx_synth.render(sound)
        half = len(samples) // 2
        first = _crossings(samples[:half])
        second = _crossings(samples[half:])
        self.assertLess(first, second, "the second note should be the higher one")

    def test_index_lists_every_wav_and_only_those(self):
        with open(os.path.join(self.out, "index.json"), encoding="utf-8") as handle:
            index = json.load(handle)
        self.assertEqual(index["schemaVersion"], 1)
        listed = {entry["file"] for entry in index["sounds"]}
        on_disk = {name for name in os.listdir(self.out) if name.endswith(".wav")}
        self.assertEqual(listed, on_disk)
        for entry in index["sounds"]:
            self.assertEqual(entry["durationMs"], self.data[entry["name"]]["durationMs"])
            self.assertEqual(entry["file"], entry["name"] + ".wav")

    def test_index_uses_fixed_key_order_and_a_trailing_newline(self):
        with open(os.path.join(self.out, "index.json"), "rb") as handle:
            raw = handle.read()
        self.assertTrue(raw.endswith(b"\n"))
        self.assertEqual(raw, export_sfx.index_bytes(json.loads(raw)["sounds"]))
        self.assertIn(b'"durationMs": 35,\n      "file": "ui_move.wav",\n      "name": "ui_move"', raw)


class DeterminismTest(common.TempCase):
    def test_two_runs_into_fresh_folders_give_identical_bytes(self):
        first = common.read_tree(self.export_to(common.REAL_DATA, "run_a"))
        second = common.read_tree(self.export_to(common.REAL_DATA, "run_b"))
        self.assertEqual(sorted(first), sorted(second))
        for path in first:
            self.assertEqual(first[path], second[path], "differs: %s" % path)

    def test_a_rerun_over_the_same_folder_keeps_the_bytes(self):
        out = self.export_to(common.REAL_DATA, "same")
        before = common.read_tree(out)
        export_sfx.run(common.REAL_DATA, out)
        self.assertEqual(common.read_tree(out), before)

    def test_a_removed_sound_takes_its_wav_and_import_file_with_it(self):
        out = self.export_to(common.REAL_DATA, "stale")
        open(os.path.join(out, "ghost.wav"), "wb").close()
        open(os.path.join(out, "ghost.wav.import"), "w").close()
        export_sfx.run(common.REAL_DATA, out)
        self.assertFalse(os.path.exists(os.path.join(out, "ghost.wav")))
        self.assertFalse(os.path.exists(os.path.join(out, "ghost.wav.import")))
        self.assertTrue(os.path.exists(os.path.join(out, "ui_move.wav")))

    def test_bad_data_writes_nothing(self):
        path = self.write_json(common.base_document(common.base_sound(volume=101)))
        out = os.path.join(self.tmp, "nothing")
        with self.assertRaises(sfx_data.SfxDataError):
            export_sfx.run(path, out)
        self.assertFalse(os.path.exists(out))


def _crossings(samples):
    count = 0
    for a, b in zip(samples, samples[1:]):
        if (a < 0) != (b < 0):
            count += 1
    return count
