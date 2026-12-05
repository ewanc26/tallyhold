# godot/scripts/ui

**Purpose.** The spike's view. `main_view.gd` renders what `SimCore` reports and holds no game state of its own.

**Public interface.** Attached to the root of `scenes/main/main.tscn`. Reads `SimCore` through `$SimCore` only.

**Dependencies.** `scripts/input` (default bindings) and the `SimCore` bridge. Status is shown with a symbol as well as colour (brief section 4).
