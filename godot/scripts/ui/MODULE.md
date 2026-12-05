# godot/scripts/ui

**Purpose.** The spike's view and its reusable controls. `main_view.gd` renders what `SimCore` reports and holds no game state of its own.

**Files.**
- `main_view.gd`: attached to the root of `scenes/main/main.tscn`. Reads `SimCore` through `$SimCore` only. It rebuilds the floors on each snapshot and restores focus afterwards, so focus never falls to nothing.
- `focus_grid.gd`: `FocusGrid.link_rows(rows)` sets explicit left, right, top and bottom focus neighbours. Where no control lies in a direction, the neighbour is the control itself.
- `floor_panel.gd`: `FloorPanel.build(floor, residents)` builds the generic panel for one snapshot floor. It names the kind, so a kind the view does not know still reads clearly and never crashes the view. Every field has a default.
- `hold_to_confirm.gd`: `HoldToConfirm`, a button for destructive actions. It emits `confirmed` only after the hold time from `InputDefaults.hold_to_confirm_ms()`. Releasing early cancels, and progress shows as text.
- `main_view.gd` also plays a sound for each action; the sounds come from `scripts/audio/sfx_player.gd`, and each has a visual equivalent in the status text (brief section 4).

**Controller rules.** Every button has an explicit focus neighbour in each direction. A rebuild restores focus to the same control, or to the default action. The default action is grabbed on start. Nothing is focusable only by mouse.

**Public interface.** `main_view.gd` has no public calls. `HoldToConfirm` exposes `begin_hold()`, `tick(delta_ms)`, `end_hold()` and `hold_ms`, and the signal `confirmed`.

**Dependencies.** `scripts/input` (default bindings and hold time) and the `SimCore` bridge. Status is shown with a symbol as well as colour (brief section 4). The smoke test in `godot/tests/smoke_boundary.gd` checks neighbours, focus restore, unknown floor kinds and the hold-to-confirm timing.
