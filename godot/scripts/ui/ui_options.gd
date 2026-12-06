class_name UiOptions
extends RefCounted
## Interface options that the player chooses in Settings. They are presentation only and never change the simulation.
## They are stored in the [interface] section of the settings file, and other sections are kept when they are written.
## Hold to confirm is off by default, so the destructive prompts keep their plain confirm button until it is turned on.

signal changed

const SECTION := "interface"
const HOLD_KEY := "hold_to_confirm"

var _hold_to_confirm := false
var _path := ""


## Reads the saved options from a ConfigFile, if it exists, and remembers the path for the setters.
## A missing or malformed file keeps the current options.
func load_settings(path: String) -> void:
	_path = path
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return
	_hold_to_confirm = bool(config.get_value(SECTION, HOLD_KEY, false))


func holds_to_confirm() -> bool:
	return _hold_to_confirm


## Sets hold to confirm, emits `changed` when it differs, and saves it when a path was given.
func set_hold_to_confirm(on: bool) -> void:
	if on == _hold_to_confirm:
		return
	_hold_to_confirm = on
	changed.emit()
	_write(HOLD_KEY, _hold_to_confirm)


func _write(key: String, value: Variant) -> void:
	if _path.is_empty():
		return
	var config := ConfigFile.new()
	config.load(_path)
	config.set_value(SECTION, key, value)
	if config.save(_path) != OK:
		push_warning("UiOptions: cannot save settings to %s" % _path)
