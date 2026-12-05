"""Generate placeholder sprite atlases and palette swatches from data/.

Usage:
  python3 tools/asset_export/export.py [--data DIR] [--out DIR] [--source DIR]

Standard library only. The same data always gives byte-identical output.
Exit status 0 on success, 1 when the data fails validation (problems are
printed to stderr, one per line).
"""
import argparse
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import build  # noqa: E402
import loader  # noqa: E402
import sources  # noqa: E402
import validate  # noqa: E402
import writer  # noqa: E402


def repo_root():
    return os.path.abspath(os.path.join(HERE, "..", ".."))


def run(data_dir, out_dir, source_dir):
    """Load, validate, build and write. Return (summary, written paths)."""
    data = loader.load(data_dir)
    summary = validate.check(data)
    found = sources.load(source_dir, data)
    outputs = build.build_all(data, found)
    written = writer.write_all(out_dir, outputs)
    summary["files"] = len(written)
    summary["source_slots"] = len(found)
    return summary, written


def main(argv=None):
    root = repo_root()
    parser = argparse.ArgumentParser(description="Export placeholder sprite atlases.")
    parser.add_argument("--data", default=os.path.join(root, "data"))
    parser.add_argument("--out", default=os.path.join(root, "godot", "assets"))
    parser.add_argument("--source", default=os.path.join(root, "art", "source"))
    args = parser.parse_args(argv)
    try:
        summary, _ = run(args.data, args.out, args.source)
    except loader.DataError as exc:
        for message in exc.messages:
            print("error: " + message, file=sys.stderr)
        return 1
    print("templates: %d, variants: %d, files written: %d, slots from source PNGs: %d"
          % (summary["templates"], summary["variants"], summary["files"],
             summary["source_slots"]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
