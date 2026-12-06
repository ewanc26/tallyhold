class_name InputEventParser
extends RefCounted
## Turns the readable names in data/input/default_bindings.json into InputEvents.
## An unknown name returns null, so the caller can warn and carry on.

const _BUTTONS := {
	"a": JOY_BUTTON_A,
	"b": JOY_BUTTON_B,
	"x": JOY_BUTTON_X,
	"y": JOY_BUTTON_Y,
	"back": JOY_BUTTON_BACK,
	"start": JOY_BUTTON_START,
	"left_stick": JOY_BUTTON_LEFT_STICK,
	"right_stick": JOY_BUTTON_RIGHT_STICK,
	"left_shoulder": JOY_BUTTON_LEFT_SHOULDER,
	"right_shoulder": JOY_BUTTON_RIGHT_SHOULDER,
	"dpad_up": JOY_BUTTON_DPAD_UP,
	"dpad_down": JOY_BUTTON_DPAD_DOWN,
	"dpad_left": JOY_BUTTON_DPAD_LEFT,
	"dpad_right": JOY_BUTTON_DPAD_RIGHT,
}

const _AXES := {
	"left_x": JOY_AXIS_LEFT_X,
	"left_y": JOY_AXIS_LEFT_Y,
	"right_x": JOY_AXIS_RIGHT_X,
	"right_y": JOY_AXIS_RIGHT_Y,
}

## Short on-screen labels for button hints. A name not listed here is shown as written.
const _LABELS := {
	"a": "A",
	"b": "B",
	"x": "X",
	"y": "Y",
	"left_shoulder": "LB",
	"right_shoulder": "RB",
	"start": "Start",
	"back": "Back",
	"left_stick": "L3",
	"right_stick": "R3",
	"dpad_up": "D-pad Up",
	"dpad_down": "D-pad Down",
	"dpad_left": "D-pad Left",
	"dpad_right": "D-pad Right",
	"left_x+": "LStick Right",
	"left_x-": "LStick Left",
	"left_y+": "LStick Down",
	"left_y-": "LStick Up",
	"right_x+": "RStick Right",
	"right_x-": "RStick Left",
	"right_y+": "RStick Down",
	"right_y-": "RStick Up",
}


## A button name ("a", "right_shoulder") or a stick direction ("left_x-", "left_y+").
static func gamepad_event(event_name: String) -> InputEvent:
	if _BUTTONS.has(event_name):
		var button := InputEventJoypadButton.new()
		button.button_index = _BUTTONS[event_name]
		return button
	if event_name.length() > 1 and (event_name.ends_with("+") or event_name.ends_with("-")):
		var axis_name := event_name.left(event_name.length() - 1)
		if _AXES.has(axis_name):
			var motion := InputEventJoypadMotion.new()
			motion.axis = _AXES[axis_name]
			motion.axis_value = 1.0 if event_name.ends_with("+") else -1.0
			return motion
	return null


## A key name as Godot spells it ("E", "Enter", "Left"). Matched by physical position, as the spike always did.
static func keyboard_event(event_name: String) -> InputEvent:
	var keycode := OS.find_keycode_from_string(event_name)
	if keycode == KEY_NONE:
		return null
	var key := InputEventKey.new()
	key.physical_keycode = keycode
	return key


static func label_for(event_name: String) -> String:
	return _LABELS.get(event_name, event_name)


## The data name for a keyboard event, such as "E" or "F11". An event with no key gives an empty string.
static func keyboard_name(event: InputEventKey) -> String:
	var code := event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
	if code == KEY_NONE:
		return ""
	return OS.get_keycode_string(code)


## The data name for a gamepad button or stick direction, or an empty string when it is not bindable.
static func gamepad_name(event: InputEvent) -> String:
	if event is InputEventJoypadButton:
		return _button_name((event as InputEventJoypadButton).button_index)
	if event is InputEventJoypadMotion:
		var motion := event as InputEventJoypadMotion
		if absf(motion.axis_value) < 0.5:
			return ""
		var axis_name := _axis_name(motion.axis)
		if axis_name.is_empty():
			return ""
		return axis_name + ("+" if motion.axis_value > 0.0 else "-")
	return ""


## The data name for a bindable event, of either device.
static func name_for(event: InputEvent) -> String:
	if event is InputEventKey:
		return keyboard_name(event as InputEventKey)
	return gamepad_name(event)


static func _button_name(button_index: int) -> String:
	for button_name in _BUTTONS:
		if _BUTTONS[button_name] == button_index:
			return button_name
	return ""


static func _axis_name(axis: int) -> String:
	for axis_name in _AXES:
		if _AXES[axis_name] == axis:
			return axis_name
	return ""
