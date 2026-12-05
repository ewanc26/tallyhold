"""Shared helpers for the sound exporter tests. Standard library only."""
import copy
import json
import os
import shutil
import sys
import tempfile
import unittest

TESTS = os.path.dirname(os.path.abspath(__file__))
EXPORT_DIR = os.path.abspath(os.path.join(TESTS, ".."))
REPO = os.path.abspath(os.path.join(EXPORT_DIR, "..", ".."))
REAL_DATA = os.path.join(REPO, "data", "audio", "sfx.json")
REQUIRED_NAMES = ("ui_move", "ui_accept", "ui_error", "build", "coin",
                  "day_end", "elevator_ding", "save", "load")
sys.path.insert(0, EXPORT_DIR)

import export_sfx  # noqa: E402
import sfx_data  # noqa: E402


def base_sound(**changes):
    """One valid sound. Keyword arguments replace fields; a value of None removes the field."""
    sound = {"name": "probe", "wave": "sine", "startHz": 440, "endHz": 440, "durationMs": 100,
             "volume": 50, "attackMs": 5, "decayMs": 20}
    for key, value in changes.items():
        if value is None:
            sound.pop(key, None)
        else:
            sound[key] = value
    return sound


def normal(**changes):
    """One valid sound as the loader returns it: defaults filled in."""
    return sfx_data.check(base_document(base_sound(**changes)))[0]


def base_document(*sounds):
    return {"schemaVersion": 1, "sounds": list(sounds) or [base_sound()]}


class TempCase(unittest.TestCase):
    """A test case with a private temporary folder, removed afterwards."""

    def setUp(self):
        self.tmp = tempfile.mkdtemp(prefix="audio_export_test_")
        self.addCleanup(shutil.rmtree, self.tmp, True)

    def write_json(self, document, name="sfx.json"):
        path =os.path.join(self.tmp, name)
        with open(path, "w", encoding="utf-8") as handle:
            json.dump(copy.deepcopy(document), handle)
        return path

    def expect_errors(self, document):
        """Check the document is rejected and return the messages."""
        with self.assertRaises(sfx_data.SfxDataError) as caught:
            sfx_data.check(document)
        return caught.exception.messages

    def export_to(self, data_path, out_name):
        out_dir = os.path.join(self.tmp, out_name)
        export_sfx.run(data_path, out_dir)
        return out_dir


def read_tree(root):
    """Return {relative path: bytes} for every file under root."""
    result = {}
    for dirpath, _, files in os.walk(root):
        for name in files:
            full = os.path.join(dirpath, name)
            with open(full, "rb") as handle:
                result[os.path.relpath(full, root)] = handle.read()
    return result
