# godot/scripts/input

**Purpose.** Default controller and keyboard bindings, installed at launch by `InputDefaults.install()`.

**Public interface.** Action IDs `end_day`, `place_home`, `upgrade_elevator`. These IDs are stable and are what remapping will target.

**Dependencies.** None. The smoke test in `godot/tests/smoke_boundary.gd` checks that each action has a gamepad event.
