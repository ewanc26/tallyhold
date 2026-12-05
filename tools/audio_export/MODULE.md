# tools/audio_export

**Purpose.** Turns the sound effect data in `data/audio/sfx.json` into 16-bit mono WAV files and an index under `godot/assets/sfx/`. Each sound is one pitch sweep or a short run of held notes, with a volume and an envelope. The sounds are placeholders, drawn by code the same way the art is (see `tools/asset_export/MODULE.md`).

**Run.**

```sh
python3 -I tools/audio_export/export_sfx.py                       # data/audio/sfx.json to godot/assets/sfx/
python3 -I tools/audio_export/export_sfx.py --data FILE --out DIR  # any sound file, any folder
```

Python 3 standard library only. Run with `-I`, so the working folder and `PYTHONPATH` are not searched for modules. The exit status is 0 on success and 1 when the data fails validation; each problem is printed to stderr as `error: sound 'NAME': field 'FIELD' ...`.

**Data (`data/audio/sfx.json`).** `schemaVersion` is 1. `sounds` is a non-empty list. Every sound has these fields:

| Field | Meaning | Range |
|---|---|---|
| `name` | File and event name, lowercase snake_case, unique | `^[a-z][a-z0-9_]*$` |
| `wave` | `sine`, `triangle`, `square` or `noise` | one of the four |
| `startHz`, `endHz` | Start and end pitch | 20 to 8000 |
| `durationMs` | Length | 20 to 2000 |
| `volume` | Level, scaled to 0.8 of full scale at 100 | 0 to 100 |
| `attackMs`, `decayMs` | Linear fade in and out. `attackMs + decayMs` must not exceed `durationMs` | 0 to 2000 each |

One optional field, `notes`, is an extension beyond the first design. It defaults to 1 and takes 1 to 4. With 1, the pitch sweeps linearly from `startHz` to `endHz`. With 2 or more, the sound holds that many equal steps from `startHz` to `endHz`, so `build`, `save` and `load` are real two-note chimes rather than glides. Every number is an integer: booleans and floats are rejected, and an unknown field is an error.

**Output.** For each sound, `<name>.wav` (16-bit mono, 22050 Hz, exactly `durationMs * 22050 // 1000` samples). `index.json` lists `{name, file, durationMs}` for every sound, in data order, with `schemaVersion` 1. The Godot front-end reads the index (`godot/scripts/audio/sfx_player.gd`). Stale `<name>.wav` files and their `.import` files are removed when a sound is deleted.

**Sample math.** Integers throughout. Sweeps are computed in millihertz, and the phase is a 32-bit accumulator read through a 1024-entry sine table. The table is computed once from `math.sin` and rounded. A run on one machine always gives the same table; a different C maths library could round an entry differently, which would change the bytes and is the one platform dependence. Noise uses a fixed-seed linear congruential generator and steps at the sound's current frequency. The amplitude is `26213 * volume // 100`, so no sample exceeds 0.8 of full scale. The WAV headers carry no timestamps, so the output is byte-identical across runs.

**Files.**
- `export_sfx.py`: command line entry point and `run()`, which validates, renders, writes the WAVs and the index, and removes stale files.
- `sfx_data.py`: loads and validates the data. `SfxDataError.messages` lists every problem.
- `sfx_synth.py`: renders one sound to samples: pitch, envelope, waves and noise.
- `tests/`: `unittest` suite. Run from the repository root with `python3 -I -m unittest discover -s tools/audio_export/tests`. `test_validate.py` covers each rejection (the sound and field are named), the real data and the command line. `test_export.py` checks that each WAV's format and frame count match the header and the data, the peak limit, the two-note shape, the index's coverage, stale-file removal, and that two runs into fresh folders give identical bytes.

**Generated output.** `godot/assets/sfx/` is marked as generated in `.gitattributes`. Godot's `.import` files are committed beside the WAVs, so the import settings are fixed in the repository. Regenerate with the command above; do not edit the files by hand.

**Limits.** A single sweep or a run of held notes is all the format can say. A chord-like sound such as `day_end` is therefore a low sweep, not a true chord, and `elevator_ding` is one sine with a long decay rather than a layered bell.
