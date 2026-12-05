"""Shared helpers for the asset exporter tests. Standard library only."""
import os
import shutil
import sys
import tempfile
import unittest

TESTS = os.path.dirname(os.path.abspath(__file__))
EXPORT_DIR = os.path.abspath(os.path.join(TESTS, ".."))
REPO = os.path.abspath(os.path.join(EXPORT_DIR, "..", ".."))
sys.path.insert(0, EXPORT_DIR)

import export  # noqa: E402

REAL_DATA = os.path.join(REPO, "data")


class TempCase(unittest.TestCase):
    """A test case with a private temporary folder, removed afterwards."""

    def setUp(self):
        self.tmp = tempfile.mkdtemp(prefix="asset_export_test_")
        self.addCleanup(shutil.rmtree, self.tmp, True)

    def copy_data(self, name="data"):
        """Copy the real data folder into the temp folder and return its path."""
        target = os.path.join(self.tmp, name)
        shutil.copytree(REAL_DATA, target)
        return target

    def export_to(self, data_dir, out_name, source_dir=None):
        out_dir = os.path.join(self.tmp, out_name)
        source = source_dir or os.path.join(self.tmp, "no-source")
        return export.run(data_dir, out_dir, source), out_dir


def read_tree(root):
    """Return {relative path: bytes} for every file under root."""
    result = {}
    for dirpath, _, files in os.walk(root):
        for name in files:
            full = os.path.join(dirpath, name)
            with open(full, "rb") as handle:
                result[os.path.relpath(full, root)] = handle.read()
    return result
