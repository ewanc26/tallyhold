# godot/scripts/debug

**Purpose.** Build-gated diagnostics for contributors. Nothing here exists in a release export.

**Files.**
- `debug_overlay.gd`: `DebugOverlay`, a full-rect control with a persistent DEBUG BUILD banner and a read-only scrollable panel. Its `enabled()` check is true for editor runs and for exports with the `tallyhold_debug` feature. It toggles with the `toggle_debug` action (F3 / R3) without taking focus, reads `SimCore.Diagnostics()` and refreshes after each day and command.

**Controller rules.** The overlay has no focusable controls, so it never changes the game's focus loop. Its only input is the remappable debug toggle.

**Public interface.** `DebugOverlay.enabled()`, `DebugOverlay.new(core)`, `toggle()` and `refresh()`.

**Dependencies.** The `SimCore` node passed in, the `toggle_debug` binding in `data/input/default_bindings.json`, and the `TALLYHOLD_DEBUG` build symbol that adds `SimCore.Diagnostics()`.
