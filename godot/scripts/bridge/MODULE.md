# godot/scripts/bridge

**Purpose.** The Godot-facing facade over `Tallyhold.Sim.Core`. `SimCore.cs` is the only file that touches both Godot and the simulation.

**Public interface (called from GDScript as `$SimCore`).**
- `NewGame(seed)`, `PlaceFloor(kind)`, `UpgradeElevator()`, `EndDay()`, `Snapshot()`.
- Signal `DayResolved(payload)`, emitted once per `EndDay`. C# signal names stay PascalCase when read from GDScript. `payload` has `day`, `report` and `snapshot`.

**Dependencies.** `Tallyhold.Sim.Core` and Godot. No game logic belongs here.

**Deviation from brief 7.6.** The brief puts the facade in `sim/Tallyhold.Sim.Godot`. Godot only compiles `.cs` files under the project root and only attaches scripts that live under `res://`, so the facade must sit in `godot/`. The `Tallyhold.Sim.Core` boundary is unchanged.
