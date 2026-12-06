# godot/scripts/input

**Purpose.** Default controller and keyboard bindings. They are data, not code: `InputDefaults.install()` reads `data/input/default_bindings.json` at launch.

**Public interface.**
- `InputDefaults.install()`: adds each action's gamepad and keyboard events to the `InputMap`. Safe to call twice.
- `InputDefaults.load_bindings()`: the parsed file (empty if it is missing or malformed, with an error logged).
- `InputDefaults.hold_to_confirm_ms()`: the hold time for hold-to-confirm controls, from `holdToConfirmMs`.
- `InputDefaults.hint(action)`: a label such as `E / RB`, built from the file, for button text.
- `InputEventParser`: turns names in the file into events. Gamepad names are button names (`a`, `right_shoulder`, `dpad_left`) or stick directions (`left_x-`, `left_y+`). Keyboard names are Godot key names (`E`, `Enter`, `Left`).

**Action IDs.** `ui_accept`, `ui_cancel`, `ui_left`, `ui_right`, `ui_up`, `ui_down`, `end_day`, `place_home`, `upgrade_elevator`, `open_settings`, `toggle_fullscreen`. These IDs are stable and are what remapping will target.

**File rules.** Each action lists `gamepad` and `keyboard` names. An unknown name logs a warning and is skipped; it never crashes. Remapping UI is not built yet.

**Dependencies.** `data/input/default_bindings.json`. The smoke test in `godot/tests/smoke_boundary.gd` checks that every action in the file has gamepad and keyboard events.
