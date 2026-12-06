# sim/Tallyhold.Sim.Cli

**Purpose.** `tallyhold-cli`: headless diagnostics, debug save editing and replay. Prints JSON with `schemaVersion` so tools can detect changes.

**Public interface.**
- Scenario: `--data <dir> [--seed N] [--days N] [--place kind]... [--upgrades N] [--save <path>]`. Prints each day's events and state hash; schema version 2.
- Edit: `--data <dir> --edit <save> --patch <edit.json> [--unsafe] [--out <save>]`. Applies the typed patch, writes through `SaveStore` (so the previous file becomes `.bak`) and prints the resulting day and hash. `--unsafe` skips the state checks, keeps the stale hash, and writes the log beside the save as `<save>.unsafe.log`; the result may not load. Tool schema version 1.
- Replay: `--data <dir> --replay <replay.json> [--compare <save>]`. Runs the seed and command list, records every resolved day's hash, and compares with the saved state and any `expectedHashes`. Exits 1 on a rejected replay or a mismatch. Tool schema version 1.

**Dependencies.** `Tallyhold.Sim.Core`. No network, no Godot.
