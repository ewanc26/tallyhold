# data

**Purpose.** Balance numbers and rules as data. Code reads these files and never hard-codes a tuning value.

**Layout.** `balance/spike.json` holds tuning. `rules/*.json` holds one rule per file, loaded in filename order and then sorted by id.

**Dependencies.** Read by `Tallyhold.Sim.Core.Data.ContentLoader`. Every value must be an integer, and every name is checked at load time.
