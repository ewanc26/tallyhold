# godot/scripts/debug

**Purpose.** Build-gated diagnostics for contributors. Nothing here exists in a release export.

**Files.**
- `debug_overlay.gd`: `DebugOverlay`, a full-rect control with a persistent DEBUG BUILD banner and a scrollable diagnostics and save-editing panel. Its `enabled()` check is true for editor runs and for exports with the `tallyhold_debug` feature. It toggles with the `toggle_debug` action (F3 / R3), reads `SimCore.Diagnostics()` and refreshes after each day and command. Five buttons edit coins, the first resident's satisfaction, the first shop's stock and demand, and elevator speed through `SimCore.DebugSaveEdit()`; the overlay saves the live game to `user://debug_edited_save.json` first, so each edit keeps the previous file as `.bak`. The panel shows the `edited` tag, a status line, and all three hive weight heads (leave, shop and job). The diagnostics font grows by the inverse of the window's scale below the 1280×720 base size, up to twice its base size, so it stays readable in a small window; long lines then wrap.

**Controller rules.** Opening the panel focuses the first edit button and closing it restores the previous focus, so the edits are reachable with a d-pad. While the panel is closed it has no visible focusable controls and never changes the game's focus loop. Its input is the remappable debug toggle.

**Public interface.** `DebugOverlay.enabled()`, `DebugOverlay.new(core)`, `toggle()` and `refresh()`.

**Dependencies.** The `SimCore` node passed in, the `toggle_debug` binding in `data/input/default_bindings.json`, and the `TALLYHOLD_DEBUG` build symbol that adds `SimCore.Diagnostics()` and `SimCore.DebugSaveEdit()`.
