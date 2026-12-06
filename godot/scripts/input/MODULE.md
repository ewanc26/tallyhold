# godot/scripts/input

**Purpose.** Default controller and keyboard bindings and the user's saved overrides. They are data, not code: `InputDefaults` reads `data/input/default_bindings.json`, and `InputBindings` layers the overrides from the shared settings file on top.

**Public interface.**
- `InputBindings.new(settings_path)`: the effective bindings for that settings file.
- `InputBindings.install()`: replaces the events for every action in the InputMap with the effective bindings.
- `InputBindings.hint(action)`: a label such as `E / RB`, built from the effective bindings, for button text.
- `InputBindings.binding(action, device)`: the effective names for `keyboard` or `gamepad`, in display order.
- `InputBindings.rebind(action, device, slot, event)`: replaces one slot and returns a result with `accepted`; a name used by another slot or action is rejected with `reason` `conflict` and its `action`. A successful change installs and saves at once and emits `changed`.
- `InputBindings.reset()`: restores the data defaults, removes the saved overrides, installs them and emits `changed`.
- `InputDefaults.install()`: adds the default events only. It is kept for tests and diagnostics; the game uses `InputBindings`.
- `InputDefaults.load_bindings()`, `InputDefaults.hold_to_confirm_ms()` and `InputDefaults.hint(action)`: the data defaults and hold time.
- `InputEventParser`: turns names in the file into events, and events back into names for the Controls screen.

**Action IDs.** `ui_accept`, `ui_cancel`, `ui_left`, `ui_right`, `ui_up`, `ui_down`, `end_day`, `place_home`, `upgrade_elevator`, `open_settings`, `toggle_fullscreen`. These IDs are stable and are what remapping targets.

**Persistence.** Overrides live in the `[input]` section of `user://settings.cfg`, keyed `<action>_<device>` with a `PackedStringArray` of binding names. Only overrides are written, so changing a default in data still applies to actions the player has not remapped. Reset removes the section and keeps the sound and window sections.

**File rules.** Each action lists `gamepad` and `keyboard` names. Gamepad names are button names (`a`, `right_shoulder`, `back`, `dpad_left`) or stick directions (`left_x-`, `left_y+`); keyboard names are Godot key names (`E`, `Enter`, `Left`, `F11`). An unknown name logs a warning and is skipped; it never crashes. The Controls screen shows every default slot separately, so actions with two keyboard or gamepad defaults keep both. Combined chords are not supported.

**Dependencies.** `data/input/default_bindings.json` and the shared settings file. The smoke test in `godot/tests/smoke_boundary.gd` checks that every action in the file has gamepad and keyboard events, that overrides round-trip and keep other sections, that duplicates are rejected, and that reset restores the defaults through the Controls screen.
