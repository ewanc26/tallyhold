# Tallyhold.Sim.Core

**Purpose.** The authoritative simulation: tower state, residents, floors (homes, shops and offices), economy, rule engine, day resolution, and state hashing. Pure C#, with no Godot types. It must stay testable headlessly.

**Public interface.**
- `Simulation.Simulation` — `PlaceFloor(kind)` (a balance floor kind, or a shop type id from `data/shops`), `UpgradeElevator()`, `RestockShop(floorId)`, `StaffOffice(floorId)`, `EndDay()`, `Snapshot()`, `State`.
- `Time.DayReport` — one resolved day's elevator trips, arrivals, departures, income, rule firings, and the events the rules ran on. The events are kept for the debug diagnostics.
- `Data.ContentLoader.Load(dataDir)` — reads `balance/spike.json`, `shops/*.json`, `rules/*.json` and `hive/network.json`.
- `Hive.HiveSpec` — the hive's shape and learning numbers from `data/hive/network.json`. Integers only.
- `Hive.HiveNetwork` — the fixed-shape integer network: one hidden layer and one leave score. `Initial(spec)` is the neutral start, `Decide(inputs)` is the pure forward pass, and `AdjustHidden` and `AdjustOutput` move weights within the limit.
- `Hive.HiveFeatures` — builds the per-resident inputs on the 0 to 100 scale, and the hive's mean satisfaction.
- `Hive.HiveLearning` — `Reward` (the clamped day reward) and `Apply` (the daily weight update).
- `Data.JsonFields` — typed integer, long and string readers shared by the loaders.
- `Quantise.Scale`, `Quantise.Gauge` — the 0–100 base-ten scale with a hidden accumulator.
- `Tower.TowerHash` — canonical FNV-1a state hash. It covers shop stock and demand, each resident's post, and every hive weight. `OfLegacy` is the version 1 hash, without the hive, used only to check version 1 saves.
- `Random.DeterministicRng` — integer-only xorshift64*.
- `Persistence.SaveFormat` — save version 3: a base-ten integer record (the RNG state is a decimal string, so JavaScript and jq keep its precision). It keeps the hidden gauge accumulators, pending events, list order, the hive weights and the `edited` tag, and it ends with the state hash. Writing is deterministic: a loaded game saves to the same bytes. Versions 1 and 2 are still read; both lack the tag, so it defaults to false. Version 1 also lacks the hive, so it gets the initial weights.
- `Persistence.SaveReader` — checks every field before building anything (ranges, references, office staffing, schema version, hive weight counts and range), then checks the stored hash. An internal overload can skip the hash check for the editor, which validates an edited document before writing a fresh hash. A failure carries a reason code and a detail.
- `Persistence.SaveStore` — files. A write goes to `.tmp`, is flushed, and replaces the save. The previous save becomes `.bak`. A damaged save is moved to `.corrupt`, so a good backup is never overwritten. A load that uses the backup says so in `Source`. `WriteText` takes save JSON through the same path, for the editor.
- `Persistence.SaveEditor` — the typed debug editor. Its patch schema version 1 edits `coins`, `day`, `elevatorSpeed`, residents by id (`satisfaction`, `home`, `job`), floors by id (`stock`, `demand`; shops only) and the hive weight arrays. Validated edits are re-read through `SaveReader` and rewritten with a fresh hash and `edited: true`; `validate: false` skips the state checks, keeps the stale hash and is logged by the caller. Integers only; gauges use 0–100.
- `Debugging.Replay` — replay schema version 1: a decimal `seed` and a command list (`place_floor` + `kind`, `upgrade_elevator`, `restock_shop` + `floorId`, `staff_office` + `floorId`, `end_day`). It records a state hash after each resolved day, can compare the final state with a save, and can compare day hashes with `expectedHashes`, naming the first divergent day.

**Dependencies.** None outside the BCL. Must not reference Godot or any float type (checked by `tools/ci/check_core.sh`).

**Decisions.**
- Quantisation uses option (b) from brief section 9: a hidden integer accumulator, quantised when read.
- Day order: events → rules → elevator trips → moves → income (rent, shop sales, office pay) → satisfaction (commute, job gain, empty-shop penalty).
- A shop's demand rises with the residents whose home floor is within `nearbyFloorRange` floors of it, and falls when it is out of stock. A shop sells `demand / demandPerUnit` units a day, capped by stock, and earns nothing while its stock is zero.
- Office income is paid per filled job each day. Employed residents gain `jobSatisfactionGain` a day. No other job effect exists yet.
- Restock and staffing are commands. Each raises `floor_restocked` or `office_staffed`, and each is rejected with a stable reason code.
- The hive (brief 6.9) chooses resident departures only. The rule threshold still decides eligibility: a resident below `leaveSatisfactionThreshold` is eligible, and the hive's leave score (quantised, from 0 to 100) decides whether an eligible resident leaves, against `leaveScoreThreshold`. Residents at or above the rule threshold always stay. The shop-choice and job-choice wiring are not done: StaffOffice is a command, and shops have no per-resident choice yet.
- The neutral start is the rule-only outcome. Hidden-to-output weights are zero and the output bias is 100, so the score saturates at 100 and every eligible resident leaves.
- Hive learning runs in step 7, after satisfaction. The reward is the change in mean satisfaction over the day, plus income divided by `rewardIncomeDivisor`, clamped to `rewardClamp`. The day's start mean is taken before events, which equals the previous day's end, so nothing extra is saved. Each decision is updated in the order it was made. A leave decision moves up on a positive reward and down on a negative one, and a stay decision does the reverse. Each weight moves by `ceil(learningRate × |reward| / rewardClamp)`, in the direction given by the signs of the activations. The update has no baseline, so a long run of same-sign rewards makes a decision oscillate near the threshold rather than settle. Learning with no eligible residents does nothing.
- Hive weights are fixed-point integers (100 is 1.00), and they are clamped to `weightLimit`. Integer division truncates toward zero, which is deterministic. The hive never draws from the RNG, so it cannot shift arrivals.
