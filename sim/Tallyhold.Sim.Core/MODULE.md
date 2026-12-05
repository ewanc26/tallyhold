# Tallyhold.Sim.Core

**Purpose.** The authoritative simulation: tower state, residents, economy, rule engine, day resolution, and state hashing. Pure C#, with no Godot types. It must stay testable headlessly.

**Public interface.**
- `Simulation.Simulation` — `PlaceFloor(kind)`, `UpgradeElevator()`, `EndDay()`, `Snapshot()`, `State`.
- `Data.ContentLoader.Load(dataDir)` — reads `balance/spike.json` and `rules/*.json`.
- `Quantise.Scale`, `Quantise.Gauge` — the 0–100 base-ten scale with a hidden accumulator.
- `Tower.TowerHash` — canonical FNV-1a state hash.
- `Random.DeterministicRng` — integer-only xorshift64*.

**Dependencies.** None outside the BCL. Must not reference Godot or any float type (checked by `tools/ci/check_core.sh`).

**Decisions.**
- Quantisation uses option (b) from brief section 9: a hidden integer accumulator, quantised when read.
- Day order: events → rules → elevator trips → moves → income → satisfaction.
