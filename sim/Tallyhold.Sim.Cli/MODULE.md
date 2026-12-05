# sim/Tallyhold.Sim.Cli

**Purpose.** `tallyhold-cli`: headless diagnostics. Runs a seeded tower for N days and prints state as JSON with `schemaVersion`.

**Public interface.** `--data <dir> [--seed N] [--days N] [--place kind]... [--upgrades N]`. Save editing arrives with the persistence module.

**Dependencies.** `Tallyhold.Sim.Core`. No network, no Godot.
