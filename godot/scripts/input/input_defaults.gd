class_name InputDefaults
extends RefCounted
## Default bindings, read from data/input/default_bindings.json and installed at launch.
## Keyboard is a fallback. Gamepad is the primary path. The action names in the file are stable IDs.
## Remapping UI is not built yet; only the data-driven defaults are.

const BINDINGS_PATH := "data/input/default_bindings.json"
## Used only if the bindings file cannot be read. It is long on purpose: a destructive hold must not be quick.
const FALLBACK_HOLD_MS := 1500


static func install() -> void:
	var actions := _actions(load_bindings())
	for action_name in actions:
		var action := StringName(action_name)
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.5)
		var entry: Dictionary = actions[action_name]
		for event_name in _names(entry, "gamepad"):
			_add_once(action, InputEventParser.gamepad_event(event_name), event_name)
		for event_name in _names(entry, "keyboard"):
			_add_once(action, InputEventParser.keyboard_event(event_name), event_name)


## The parsed file, or an empty dictionary if it is missing or malformed (an error is logged).
static func load_bindings() -> Dictionary:
	var path := ProjectSettings.globalize_path("res://").path_join("../" + BINDINGS_PATH).simplify_path()
	if not FileAccess.file_exists(path):
		push_error("Bindings file not found: %s" % path)
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Bindings file is not a JSON object: %s" % path)
		return {}
	return parsed


static func hold_to_confirm_ms() -> int:
	return int(load_bindings().get("holdToConfirmMs", FALLBACK_HOLD_MS))


## Button hint such as "E / RB", built from the first keyboard and gamepad events for the action.
static func hint(action: StringName) -> String:
	var entry: Dictionary = _actions(load_bindings()).get(String(action), {})
	var parts: Array[String] = []
	var keys := _names(entry, "keyboard")
	var pads := _names(entry, "gamepad")
	if not keys.is_empty():
		parts.append(keys[0])
	if not pads.is_empty():
		parts.append(InputEventParser.label_for(pads[0]))
	return " / ".join(parts)


static func _actions(bindings: Dictionary) -> Dictionary:
	var actions: Variant = bindings.get("actions", {})
	return actions if typeof(actions) == TYPE_DICTIONARY else {}


static func _names(entry: Dictionary, device: String) -> Array[String]:
	var names: Array[String] = []
	for value in entry.get(device, []):
		names.append(str(value))
	return names


## Adds the event unless the action already has it. An unknown name is warned about and skipped.
static func _add_once(action: StringName, ev: InputEvent, event_name: String) -> void:
	if ev == null:
		push_warning("Unknown binding '%s' for action '%s'" % [event_name, action])
		return
	if not InputMap.action_has_event(action, ev):
		InputMap.action_add_event(action, ev)
