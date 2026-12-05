"""Generate sound effect WAV files and their index from data/audio/sfx.json.

Usage:
  python3 -I tools/audio_export/export_sfx.py [--data FILE] [--out DIR]

Writes DIR/<name>.wav (16-bit mono, 22050 Hz) and DIR/index.json. Standard
library only. The same data always gives byte-identical output: no timestamps,
a fixed noise seed and integer sample math. Exit status 0 on success, 1 when
the data fails validation (problems are printed to stderr, one per line).
"""
import argparse
import json
import os
import struct
import sys
import wave

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import sfx_data  # noqa: E402
import sfx_synth  # noqa: E402

INDEX_NAME = "index.json"
INDEX_SCHEMA_VERSION = 1


def repo_root():
    return os.path.abspath(os.path.join(HERE, "..", ".."))


def write_wav(path, samples):
    """Write one mono 16-bit WAV. The wave module adds no timestamps, so the bytes depend only on the samples."""
    with wave.open(path, "wb") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(sfx_synth.RATE)
        handle.writeframes(struct.pack("<%dh" % len(samples), *samples))


def index_bytes(entries):
    document = {"schemaVersion": INDEX_SCHEMA_VERSION, "sounds": entries}
    return (json.dumps(document, indent=2, sort_keys=True) + "\n").encode("utf-8")


def clear_stale(out_dir, keep):
    """Remove WAV files and their Godot .import files that no longer belong to a sound."""
    for file_name in os.listdir(out_dir):
        if file_name.endswith(".wav") and file_name not in keep:
            os.remove(os.path.join(out_dir, file_name))
            import_file = os.path.join(out_dir, file_name + ".import")
            if os.path.exists(import_file):
                os.remove(import_file)


def run(data_path, out_dir):
    """Validate, render and write. Return the index entries, in data order."""
    sounds = sfx_data.load(data_path)
    os.makedirs(out_dir, exist_ok=True)
    entries = []
    for sound in sounds:
        file_name = sound["name"] + ".wav"
        write_wav(os.path.join(out_dir, file_name), sfx_synth.render(sound))
        entries.append({"name": sound["name"], "file": file_name, "durationMs": sound["durationMs"]})
    clear_stale(out_dir, {entry["file"] for entry in entries})
    with open(os.path.join(out_dir, INDEX_NAME), "wb") as handle:
        handle.write(index_bytes(entries))
    return entries


def main(argv=None):
    root = repo_root()
    parser = argparse.ArgumentParser(description="Export sound effects.")
    parser.add_argument("--data", default=os.path.join(root, "data", "audio", "sfx.json"))
    parser.add_argument("--out", default=os.path.join(root, "godot", "assets", "sfx"))
    args = parser.parse_args(argv)
    try:
        entries = run(args.data, args.out)
    except sfx_data.SfxDataError as exc:
        for message in exc.messages:
            print("error: " + message, file=sys.stderr)
        return 1
    print("sounds: %d, files written: %d" % (len(entries), len(entries) + 1))
    return 0


if __name__ == "__main__":
    sys.exit(main())
