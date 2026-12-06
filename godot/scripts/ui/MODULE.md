# godot/scripts/ui

**Purpose.** The spike's view and its reusable controls. `main_view.gd` renders what `SimCore` reports and holds no game state of its own.

**Files.**
- `main_view.gd`: attached to the root of `scenes/main/main.tscn`. Reads `SimCore` through `$SimCore` only. It rebuilds the floors on each snapshot and restores focus afterwards, so focus never falls to nothing.
- `focus_grid.gd`: `FocusGrid.link_rows(rows)` sets explicit left, right, top and bottom focus neighbours. Where no control lies in a direction, the neighbour is the control itself.
- `floor_panel.gd`: `FloorPanel.build(floor, residents)` builds the generic panel for one snapshot floor. It names the kind, so a kind the view does not know still reads clearly and never crashes the view. Every field has a default.
- `hold_to_confirm.gd`: `HoldToConfirm`, a button for destructive actions. It emits `confirmed` only after the hold time from `InputDefaults.hold_to_confirm_ms()`. Releasing early cancels, and progress shows as text.
- `settings_layer.gd`, `settings_panel.gd` and `sound_controls.gd`: the modal Settings layer, its content, and the reusable sound row. The panel has sound controls, Reset to defaults, and a Display section with Fullscreen and Integer scaling toggles that switch the real window mode and content scaling.
- `window_state.gd`: `WindowState` is a node added by `main_view.gd`. It restores the saved size, maximized flag, fullscreen flag and integer-scaling flag on launch, remembers the last windowed size while maximized or fullscreen, and saves the state when the window closes, after a resize settles, immediately when the window maximizes, or shortly after a Display change via `request_save()`. Its static `load_state(path)` and `save_state(path, size, maximized, fullscreen, integer_scaling)` read and write only the `[window]` section, keeping other sections; a zero size preserves the saved dimensions. `apply_integer_scaling(window, on)` switches content scaling and raises the minimum window size to the base viewport while integer scaling is on.
- `main_view.gd` also plays a sound for each action; the sounds come from `scripts/audio/sfx_player.gd`, and each has a visual equivalent in the status text (brief section 4).

**Controller rules.** Every button has an explicit focus neighbour in each direction. A rebuild restores focus to the same control, or to the default action. The default action is grabbed on start. Nothing is focusable only by mouse.

**Public interface.** `main_view.gd` has no public calls. `HoldToConfirm` exposes `begin_hold()`, `tick(delta_ms)`, `end_hold()` and `hold_ms`, and the signal `confirmed`. `WindowState` exposes `save()` and `request_save()`, plus the static `load_state(path)`, `save_state(path, size, maximized, fullscreen, integer_scaling)` and `apply_integer_scaling(window, on)`.

**Dependencies.** `scripts/input` (default bindings and hold time) and the `SimCore` bridge. Status is shown with a symbol as well as colour (brief section 4). The smoke test in `godot/tests/smoke_boundary.gd` checks neighbours, focus restore, unknown floor kinds, the hold-to-confirm timing and the window-state file round trip. The windowed test in `godot/tests/windowed_state.gd` covers maximized and fullscreen, saves and relaunches in separate processes, checks the restored mode and last windowed size, and exercises the Settings Fullscreen and Integer scaling toggles and their immediate saves, and checks a settled resize and a maximize save without closing; it needs a display and is not part of headless CI.
