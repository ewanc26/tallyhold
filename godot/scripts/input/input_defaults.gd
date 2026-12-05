class_name InputDefaults
extends RefCounted
## Default bindings, installed at launch. Keyboard is a fallback. Gamepad is the primary path.
## Frequent actions sit on the shoulder buttons. Nothing needs rapid repeated presses.
## Full remapping arrives with the settings screen; the action names here are the stable IDs.
## Menu navigation (ui_left, ui_right, ui_up, ui_down) already has d-pad and stick bindings in Godot.


static func install() -> void:
	# Godot 4.7's default ui_accept has no gamepad button, so A is bound here (probed, not assumed).
	_bind(&"ui_accept", [_pad(JOY_BUTTON_A)])
	_bind(&"ui_cancel", [_pad(JOY_BUTTON_B)])
	_bind(&"end_day", [_key(KEY_E), _pad(JOY_BUTTON_RIGHT_SHOULDER)])
	_bind(&"place_home", [_key(KEY_H), _pad(JOY_BUTTON_LEFT_SHOULDER)])
	_bind(&"upgrade_elevator", [_key(KEY_U), _pad(JOY_BUTTON_Y)])


static func _bind(action: StringName, events: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.5)
	for ev in events:
		InputMap.action_add_event(action, ev)


static func _key(keycode: Key) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.physical_keycode = keycode
	return ev


static func _pad(button: JoyButton) -> InputEventJoypadButton:
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	return ev
