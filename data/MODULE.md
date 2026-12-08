# data

**Purpose.** Balance numbers, rules and input defaults as data. Code reads these files and never hard-codes a tuning value or a default binding.

**Layout.**
- `balance/spike.json` holds tuning, including the restock cost, office income per job, job satisfaction gain, and the floor table. Each floor kind has a `cost`, a `capacity` and a `jobs` count. Homes have `jobs` 0. Offices have a positive `jobs`.
- `shops/<id>.json` holds one shop type. The `id` must match the file name. It must not reuse a floor kind, and the loader rejects it if it does. A shop holds starting stock and demand, demand gain and decay, the price per unit, the restock amount, the nearby floor range, and the satisfaction loss for an empty shop.
- `rules/*.json` holds one rule per file, loaded in filename order and then sorted by id.
- `hive/network.json` holds the hive network (brief 6.9), schemaVersion 1, integers only: the hidden layer size, the learning rate, the reward clamp and income divisor, the weight limit, the initial hidden and bias weights, and the leave score threshold. Weights are fixed-point, where 100 is 1.00. The input count and the three output heads (leave, shop and job) are fixed by the code, not by this file. The neutral start leaves every eligible resident leaving and gives every shop and job an equal score, so the shipped numbers reproduce the rule-only outcome before any learning.
- `animations/<template>.json` holds the animation clips for one asset template (schemaVersion 1): name, fps, loop mode, frames and optional slots and styles. The asset exporter reads it (`tools/asset_export/anim_check.py`). It is not read by the core or Godot code.
- `input/default_bindings.json` holds the default controller and keyboard bindings, and `holdToConfirmMs`. Its action IDs are stable. It is read by Godot (`godot/scripts/input`), not by the core, so it may hold strings.
- `audio/sfx.json` holds the sound effects: one entry per sound, with a name, a wave, a pitch sweep or a run of notes, a duration, a volume and an envelope. `tools/audio_export` reads it and writes `godot/assets/sfx`. It is read by the asset tool and Godot, not by the core, so it may hold strings.

**Dependencies.** `balance/`, `shops/`, `rules/` and `hive/` are read by `Tallyhold.Sim.Core.Data.ContentLoader`. Every value there must be an integer, and every name is checked at load time. `input/` is read only by the Godot front-end.

## Shop profiles

The six shop types were placeholders that copied the cafe. The milestone 5 balance pass gives each its own numbers. The cafe is the baseline and is unchanged. Every type keeps the same field set and is read by `ShopSpec`.

| Type | Profile | Cost | Stock / restock | Price / per unit | Demand gain / decay | Range | Empty: demand drop / satisfaction loss |
|---|---|---|---|---|---|---|---|
| cafe (baseline) | steady, the reference shop | 40 | 60 / 50 | 3 / 10 | 2 / 1 | 2 | 10 / 5 |
| bakery | cheap, high volume, perishable, restocked often | 30 | 40 / 30 | 2 / 6 | 2 / 1 | 2 | 15 / 4 |
| bookshop | slow to build, long-lived demand, big stock, draws from further away | 50 | 80 / 80 | 4 / 12 | 1 / 0 | 3 | 5 / 2 |
| clothing | high ticket, fastest demand swings, big restocks | 60 | 50 / 40 | 5 / 12 | 3 / 2 | 2 | 12 / 6 |
| electronics | expensive to open, few large sales, small stock, far reach | 60 | 20 / 20 | 9 / 25 | 2 / 1 | 3 | 20 / 3 |
| florist | cheap to open, demand follows residents quickly, perishable | 30 | 40 / 25 | 3 / 8 | 2 / 2 | 2 | 15 / 3 |
| pharmacy | essential, steady demand that does not decay, residents notice when empty | 50 | 60 / 60 | 3 / 10 | 2 / 0 | 3 | 20 / 10 |

**Income band.** `sim/Tallyhold.Sim.Tests/ShopBalanceTests.cs` runs each type in one fixed scenario: a home floor, one shop, residents arriving at the shipped chance, rent off, and a restock whenever the shop is empty. Over 30 days (seed 2026) each type must earn between half and twice the cafe's income. The cafe earns 600 in that scenario, so the band is 300 to 1200. The shipped types earn 460 (bookshop) to 850 (clothing), about 0.77 to 1.42 of the cafe. The band is wide enough for different shapes and narrow enough that no shop is a trap or dominates. The spread should come from how a shop sells, not from paying far more.

Rent is off in the scenario so that the test isolates shop income. Restock cost is not counted as income. Seed 1 differs by up to about 40 coins from the figures above, and the other seeds tried give the same figures, so the band has room to spare.

**Upkeep.** Every day the tower pays its upkeep after income. Floor kinds carry their own `upkeep` in `data/balance/spike.json`: home 2, office 3, park 1. Each shop pays the `upkeep` in its own file under `data/shops/` (2 in every shop today), so shop types can cost different amounts to run. The elevator costs `elevatorRunningCostPerSpeed` (1) for each speed tier, so speed 3 costs 3 a day. Each built landmark also costs `landmarkUpkeep` (20) a day, so the late-game sink is an ongoing drain as well as a one-off price. Coins that cannot cover the day's upkeep are a shortfall, and each resident loses `unpaidSatisfactionLoss` (5) satisfaction.

**Rent levels.** The player chooses the rent a resident pays (`rentLevels` in `data/balance/spike.json`). The base is `rentPerResident` (5), and each level is a whole percentage of it: 60 (rent 3, +3 satisfaction a day), 100 (rent 5, no change, the starting level), 140 (rent 7, -3 a day) and 200 (rent 10, -6 a day). A level whose rent is not a whole number of coins is a load error. Higher rent earns more only while residents stay above `rentSatisfactionThreshold`, so the player trades income against contentment. A resident below the threshold pays no rent at all, and the threshold reads the shown value, so a raw 35 counts as 40. A dear rent that drops residents under the threshold can starve the tower: the income stops while the upkeep carries on.

**Landmarks.** `landmarkBaseCost` (4000), `maxLandmarks` (12) and `landmarkSatisfaction` (1) set the late-game coin sink. The next landmark costs the base price times the number built, times one for every full `landmarkResidentsPerStep` (10) residents above the first step, so a tower under ten residents pays 4,000 and a tower of 120 pays twelve times as much. The price follows residents, not floors, because a tower can build floors without residents. Each adds one satisfaction to every resident a day.

**Elevator capacity and cars.** The shaft starts with one car, speed 3, and one resident per trip. `startingElevatorCapacity`, `maxElevatorCapacity` (4) and `elevatorCapacityUpgradeCost` (60) govern capacity. `startingElevatorCars`, `maxElevatorCars` (3) and `elevatorCarCost` (150) govern cars. Daily capacity is speed times cars times capacity, so the full shaft carries 10 × 3 × 4 = 120 residents a day. The `congestion_penalty` rule compares residents with `elevator.daily_capacity`, so it applies only when the shaft cannot carry everyone.
