# data

**Purpose.** Balance numbers, rules and input defaults as data. Code reads these files and never hard-codes a tuning value or a default binding.

**Layout.**
- `balance/spike.json` holds tuning, including the restock cost, office income per job, job satisfaction gain, and the floor table. Each floor kind has a `cost`, a `capacity` and a `jobs` count. Homes have `jobs` 0. Offices have a positive `jobs`.
- `shops/<id>.json` holds one shop type. The `id` must match the file name. It must not reuse a floor kind, and the loader rejects it if it does. A shop holds starting stock and demand, demand gain and decay, the price per unit, the restock amount, the nearby floor range, and the satisfaction loss for an empty shop.
- `rules/*.json` holds one rule per file, loaded in filename order and then sorted by id.
- `animations/<template>.json` holds the animation clips for one asset template (schemaVersion 1): name, fps, loop mode, frames and optional slots and styles. The asset exporter reads it (`tools/asset_export/anim_check.py`). It is not read by the core or Godot code.
- `input/default_bindings.json` holds the default controller and keyboard bindings, and `holdToConfirmMs`. Its action IDs are stable. It is read by Godot (`godot/scripts/input`), not by the core, so it may hold strings.

**Dependencies.** `balance/`, `shops/` and `rules/` are read by `Tallyhold.Sim.Core.Data.ContentLoader`. Every value there must be an integer, and every name is checked at load time. `input/` is read only by the Godot front-end.
