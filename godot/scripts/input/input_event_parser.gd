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
