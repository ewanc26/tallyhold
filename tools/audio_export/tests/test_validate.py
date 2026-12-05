"""Validation of data/audio/sfx.json: every rejection names the sound and the field."""
import contextlib
import io
import os

import common
import export_sfx
import sfx_data


class RealDataTest(common.TempCase):
    def test_shipped_data_loads_with_every_required_sound(self):
        names = [sound["name"] for sound in sfx_data.load(common.REAL_DATA)]
        self.assertEqual(sorted(names), sorted(common.REQUIRED_NAMES))

    def test_shipped_sounds_are_under_900_ms(self):
        for sound in sfx_data.load(common.REAL_DATA):
            self.assertLess(sound["durationMs"], 900, sound["name"])

    def test_missing_file_is_reported_with_its_path(self):
        missing = os.path.join(self.tmp, "nope.json")
        with self.assertRaises(sfx_data.SfxDataError) as caught:
            sfx_data.load(missing)
        self.assertIn("nope.json", caught.exception.messages[0])

    def test_invalid_json_is_reported(self):
        path = os.path.join(self.tmp, "bad.json")
        with open(path, "w", encoding="utf-8") as handle:
            handle.write("{ not json")
        with self.assertRaises(sfx_data.SfxDataError) as caught:
            sfx_data.load(path)
        self.assertIn("not valid JSON", caught.exception.messages[0])


class FieldValidationTest(common.TempCase):
    def assert_rejected(self, sound_changes, sound_name, field, document=None):
        document = document or common.base_document(common.base_sound(**sound_changes))
        messages = self.expect_errors(document)
        joined = "\n".join(messages)
        self.assertIn("'%s'" % sound_name, joined)
        self.assertIn("'%s'" % field, joined)

    def test_a_valid_sound_passes_and_gets_notes_one(self):
        (sound,) = sfx_data.check(common.base_document(common.base_sound()))
        self.assertEqual(sound["notes"], 1)

    def test_missing_required_field_is_named(self):
        self.assert_rejected({"volume": None}, "probe", "volume")

    def test_unknown_field_is_named(self):
        self.assert_rejected({"pitch": 3}, "probe", "pitch")

    def test_name_must_be_snake_case(self):
        for bad in ("Ui_move", "ui-move", "1beep", "ui move"):
            self.assert_rejected({"name": bad}, bad, "name")

    def test_wave_must_be_known(self):
        self.assert_rejected({"wave": "saw"}, "probe", "wave")

    def test_frequency_range(self):
        self.assert_rejected({"startHz": 19}, "probe", "startHz")
        self.assert_rejected({"endHz": 8001}, "probe", "endHz")
        sfx_data.check(common.base_document(common.base_sound(startHz=20, endHz=8000)))

    def test_duration_range(self):
        self.assert_rejected({"durationMs": 19}, "probe", "durationMs")
        self.assert_rejected({"durationMs": 2001}, "probe", "durationMs")

    def test_volume_range(self):
        self.assert_rejected({"volume": 101}, "probe", "volume")
        self.assert_rejected({"volume": -1}, "probe", "volume")

    def test_floats_are_rejected(self):
        self.assert_rejected({"durationMs": 100.0}, "probe", "durationMs")
        self.assert_rejected({"startHz": 440.5}, "probe", "startHz")

    def test_booleans_are_rejected_as_numbers(self):
        self.assert_rejected({"volume": True}, "probe", "volume")

    def test_strings_are_rejected_as_numbers(self):
        self.assert_rejected({"volume": "50"}, "probe", "volume")

    def test_attack_and_decay_must_fit_the_duration(self):
        messages = self.expect_errors(common.base_document(
            common.base_sound(durationMs=30, attackMs=20, decayMs=20)))
        self.assertIn("'probe'", messages[0])
        self.assertIn("attackMs + decayMs", messages[0])

    def test_attack_and_decay_may_fill_the_duration_exactly(self):
        sfx_data.check(common.base_document(common.base_sound(durationMs=30, attackMs=10, decayMs=20)))

    def test_notes_range(self):
        self.assert_rejected({"notes": 0}, "probe", "notes")
        self.assert_rejected({"notes": 5}, "probe", "notes")
        (sound,) = sfx_data.check(common.base_document(common.base_sound(notes=2)))
        self.assertEqual(sound["notes"], 2)


class DocumentValidationTest(common.TempCase):
    def test_schema_version_must_be_one(self):
        document = common.base_document()
        document["schemaVersion"] = 2
        self.assertIn("schemaVersion", "\n".join(self.expect_errors(document)))

    def test_schema_version_true_is_not_one(self):
        document = common.base_document()
        document["schemaVersion"] = True
        self.assertIn("schemaVersion", "\n".join(self.expect_errors(document)))

    def test_top_level_must_be_an_object(self):
        self.assertIn("JSON object", self.expect_errors([1, 2])[0])

    def test_sounds_must_be_a_non_empty_list(self):
        document = common.base_document()
        document["sounds"] = []
        self.assertIn("'sounds'", self.expect_errors(document)[0])

    def test_duplicate_names_are_named(self):
        document = common.base_document(common.base_sound(), common.base_sound())
        messages = "\n".join(self.expect_errors(document))
        self.assertIn("'probe'", messages)
        self.assertIn("duplicate", messages)

    def test_every_problem_is_reported_not_just_the_first(self):
        document = common.base_document(common.base_sound(volume=200),
                                        common.base_sound(name="other", wave="saw"))
        messages = self.expect_errors(document)
        self.assertEqual(len(messages), 2)

    def test_a_bad_file_fails_from_the_command_line_with_the_sound_name(self):
        document = common.base_document(common.base_sound(durationMs=5000))
        path = self.write_json(document)
        err = io.StringIO()
        with contextlib.redirect_stderr(err):
            status = export_sfx.main(["--data", path, "--out", os.path.join(self.tmp, "out")])
        self.assertEqual(status, 1)
        self.assertIn("error: sound 'probe': field 'durationMs'", err.getvalue())
