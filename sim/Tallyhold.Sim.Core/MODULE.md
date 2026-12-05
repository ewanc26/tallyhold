# Tallyhold.Sim.Core

**Purpose.** The authoritative simulation: tower state, residents, floors (homes, shops and offices), economy, rule engine, day resolution, and state hashing. Pure C#, with no Godot types. It must stay testable headlessly.

**Public interface.**
- `Simulation.Simulation` — `PlaceFloor(kind)` (a balance floor kind, or a shop type id from `data/shops`), `UpgradeElevator()`, `RestockShop(floorId)`, `StaffOffice(floorId)`, `EndDay()`, `Snapshot()`, `State`.
- `Data.ContentLoader.Load(dataDir)` — reads `balance/spike.json`, `shops/*.json` and `rules/*.json`.
- `Data.JsonFields` — typed integer, long and string readers shared by the loaders.
- `Quantise.Scale`, `Quantise.Gauge` — the 0–100 base-ten scale with a hidden accumulator.
- `Tower.TowerHash` — canonical FNV-1a state hash. It covers shop stock and demand, and each resident's post.
- `Random.DeterministicRng` — integer-only xorshift64*.

**Dependencies.** None outside the BCL. Must not reference Godot or any float type (checked by `tools/ci/check_core.sh`).

**Decisions.**
- Quantisation uses option (b) from brief section 9: a hidden integer accumulator, quantised when read.
- Day order: events → rules → elevator trips → moves → income (rent, shop sales, office pay) → satisfaction (commute, job gain, empty-shop penalty).
- A shop's demand rises with the residents whose home floor is within `nearbyFloorRange` floors of it, and falls when it is out of stock. A shop sells `demand / demandPerUnit` units a day, capped by stock, and earns nothing while its stock is zero.
- Office income is paid per filled job each day. Employed residents gain `jobSatisfactionGain` a day. No other job effect exists yet.
- Restock and staffing are commands. Each raises `floor_restocked` or `office_staffed`, and each is rejected with a stable reason code.
