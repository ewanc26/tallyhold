# data

**Purpose.** Balance numbers and rules as data. Code reads these files and never hard-codes a tuning value.

**Layout.**
- `balance/spike.json` holds tuning, including the restock cost, office income per job, job satisfaction gain, and the floor table. Each floor kind has a `cost`, a `capacity` and a `jobs` count. Homes have `jobs` 0. Offices have a positive `jobs`.
- `shops/<id>.json` holds one shop type. The `id` must match the file name. It must not reuse a floor kind, and the loader rejects it if it does. A shop holds starting stock and demand, demand gain and decay, the price per unit, the restock amount, the nearby floor range, and the satisfaction loss for an empty shop.
- `rules/*.json` holds one rule per file, loaded in filename order and then sorted by id.

**Dependencies.** Read by `Tallyhold.Sim.Core.Data.ContentLoader`. Every value must be an integer, and every name is checked at load time.
