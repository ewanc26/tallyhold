# godot/scripts/bridge

**Purpose.** The Godot-facing facade over `Tallyhold.Sim.Core`. `SimCore.cs` is the only file that touches both Godot and the simulation.

**Public interface (called from GDScript as `$SimCore`).**
- `NewGame(seed)`, `PlaceFloor(kind)`, `UpgradeElevator()`, `RestockShop(floorId)`, `StaffOffice()` (the hive chooses the office and resident), `StaffOfficeAt(floorId)` (an explicit office), `EndDay()`, `Snapshot()`.
- `SaveGame(path)` returns `{accepted, reason}`. In a debug build it first sets the state's `edited` tag, so every save written there carries it. `LoadGame(path)` returns `{accepted, reason, source, detail}` and replaces the game when accepted. `source` is `main` or `backup`. A load from the backup says why the main save was rejected in `detail`. Paths may be `user://`.
- `PlaceFloor`, `UpgradeElevator`, `RestockShop`, `StaffOffice` and `StaffOfficeAt` return `{accepted, reason}`.
- Each floor in a snapshot has `id`, `kind`, `capacity`, `occupants`, `stock`, `demand`, `jobs` and `filled`. The last four are 0 where they do not apply.
- - Each resident has `id`, `home_floor_id`, `satisfaction` and `job_floor_id` (-1 while unemployed).
- Signal `DayResolved(payload)`, emitted once per `EndDay`. C# signal names stay PascalCase when read from GDScript. `payload` has `day`, `report` and `snapshot`; `report` also carries the day's `events`.
- `Diagnostics()` returns the debug overlay's dictionary: the day, coins, `edited` tag and state hash, every resolved day's hash and report, residents with slot indices, shops, offices, elevator, and the hive's hidden, leave, shop and job weights. It exists only in builds that define `TALLYHOLD_DEBUG` (Debug and ExportDebug), so a release export has no diagnostics code.
- `DebugSaveEdit(patchJson, path)` applies a typed `SaveEditor` patch to an existing save, writes it with a fresh hash and the `edited` tag, and replaces the current game. Returns `{accepted, reason, detail, edited}`. It is inside the `TALLYHOLD_DEBUG` block.

**Dependencies.** `Tallyhold.Sim.Core` and Godot. No game logic belongs here.

**Deviation from brief 7.6.** The brief puts the facade in `sim/Tallyhold.Sim.Godot`. Godot only compiles `.cs` files under the project root and only attaches scripts that live under `res://`, so the facade must sit in `godot/`. The `Tallyhold.Sim.Core` boundary is unchanged.
