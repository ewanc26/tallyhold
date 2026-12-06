class_name InputBindings
extends RefCounted
## The effective keyboard and gamepad bindings: the data defaults with the user's saved overrides.
## It installs the events into the InputMap, reports button hints, and writes only the `[input]` section of the
## shared settings file, so sound and window saves keep their data and this keeps its own.

signal changed

const SECTION := "input"
const DEVICES := ["keyboard", "gamepad"]

var _path := ""
var _defaults := {}
var _overrides := {}
var _bindings := {}


func _init(path: String) -> void:
	_path = path
	_defaults = _read_defaults()
	_overrides = _read_overrides()
	_rebuild()


## Installs the effective bindings into the InputMap, replacing the events these actions already had.
func install() -> void:
	for action_name in _bindings:
		var action := StringName(action_name)
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.5)
		InputMap.action_erase_events(action)
		for event_name in _bindings[action_name]["gamepad"]:
			var gamepad_event := InputEventParser.gamepad_event(str(event_name))
			if gamepad_event != null:
				InputMap.action_add_event(action, gamepad_event)
		for event_name in _bindings[action_name]["keyboard"]:
			var keyboard_event := InputEventParser.keyboard_event(str(event_name))
			if keyboard_event != null:
				InputMap.action_add_event(action, keyboard_event)


## A button hint such as "E / RB", built from the first saved keyboard and gamepad bindings.
func hint(action: StringName) -> String:
	var entry: Dictionary = _bindings.get(String(action), {})
	var parts: Array[String] = []
	var keyboards: Array = entry.get("keyboard", [])
	var gamepads: Array = entry.get("gamepad", [])
	if not keyboards.is_empty():
		parts.append(InputEventParser.label_for(str(keyboards[0])))
	if not gamepads.is_empty():
		parts.append(InputEventParser.label_for(str(gamepads[0])))
	return " / ".join(parts)


## The effective names for one action and device, in display order.
func binding(action: String, device: String) -> Array[String]:
	var names: Array[String] = []
	var entry: Dictionary = _bindings.get(action, {})
	for binding_name in entry.get(device, []):
		names.append(str(binding_name))
	return names


## Replaces one binding slot with the input event. A name already used by another slot or action is rejected,
## because one input cannot drive two actions. A successful change is installed and saved at once.
func rebind(action: String, device: String, slot: int, event: InputEvent) -> Dictionary:
	if not _bindings.has(action) or not _bindings[action].has(device):
		return {"accepted": false, "reason": "missing"}
	var names := binding(action, device)
	if slot < 0 or slot >= names.size():
		return {"accepted": false, "reason": "missing"}
	var event_name := InputEventParser.name_for(event)
	if event_name.is_empty():
		return {"accepted": false, "reason": "unsupported"}
	if names[slot] == event_name:
		return {"accepted": true, "binding": event_name}
	var conflict := _conflict(action, device, event_name, slot)
	if not conflict.is_empty():
		return {"accepted": false, "reason": "conflict", "action": conflict}
	names[slot] = event_name
	if not _overrides.has(action):
		_overrides[action] = {}
	_overrides[action][device] = names
	_rebuild()
	install()
	save()
	changed.emit()
	return {"accepted": true, "binding": event_name}


## Restores every binding to the data defaults and removes the saved overrides.
func reset() -> void:
	_overrides.clear()
	_rebuild()
	install()
	save()
	changed.emit()


func _conflict(action: String, device: String, event_name: String, slot: int) -> String:
	for other_action in _bindings:
		var names: Array = _bindings[other_action][device]
		for i in names.size():
			if other_action == action and i == slot:
				continue
			if str(names[i]) == event_name:
				return other_action
	return ""


func _read_defaults() -> Dictionary:
	var actions: Dictionary = InputDefaults.load_bindings().get("actions", {})
	var defaults := {}
	for action_name in actions:
		var entry: Dictionary = actions[action_name]
		defaults[action_name] = {
			"keyboard": _strings(entry.get("keyboard", [])),
			"gamepad": _strings(entry.get("gamepad", [])),
		}
	return defaults


func _read_overrides() -> Dictionary:
	var overrides := {}
	var config := ConfigFile.new()
	if config.load(_path) != OK:
		return overrides
	for action_name in _defaults:
		var entry := {}
		for device in DEVICES:
			var key := _key(action_name, device)
			if not config.has_section_key(SECTION, key):
				continue
			var names := _strings(config.get_value(SECTION, key, []))
			if not names.is_empty():
				entry[device] = names
		if not entry.is_empty():
			overrides[action_name] = entry
	return overrides


func _rebuild() -> void:
	_bindings.clear()
	for action_name in _defaults:
		var entry := {}
		for device in DEVICES:
			var names: Array = _defaults[action_name][device].duplicate()
			if _overrides.has(action_name) and _overrides[action_name].has(device):
				names = _overrides[action_name][device].duplicate()
			entry[device] = names
		_bindings[action_name] = entry


## Writes only the overrides, keeping the other settings sections, and removes the section when none remain.
func save() -> void:
	var config := ConfigFile.new()
	config.load(_path)
	if config.has_section(SECTION):
		config.erase_section(SECTION)
	for action_name in _overrides:
		for device in _overrides[action_name]:
			config.set_value(SECTION, _key(action_name, device),
				PackedStringArray(_overrides[action_name][device]))
	var error := config.save(_path)
	if error != OK:
		push_warning("InputBindings: cannot save bindings to %s" % _path)


static func _key(action: String, device: String) -> String:
	return "%s_%s" % [action, device]


static func _strings(value: Variant) -> Array[String]:
	var names: Array[String] = []
	if typeof(value) == TYPE_STRING:
		names.append(str(value))
	elif typeof(value) == TYPE_ARRAY or typeof(value) == TYPE_PACKED_STRING_ARRAY:
		for item in value:
			names.append(str(item))
	return names
