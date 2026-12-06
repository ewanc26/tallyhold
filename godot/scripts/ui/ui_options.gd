class_name UiOptions
extends RefCounted
## Interface options that the player chooses in Settings. They are presentation only and never change the simulation.
## They are stored in the [interface] section of the settings file, and other sections are kept when they are written.
## Hold to confirm is off by default, so the destructive prompts keep their plain confirm button until it is turned on.

signal changed

const SECTION := "interface"
const HOLD_KEY := "hold_to_confirm"
const TEXT_KEY := "text_scale"
## The text sizes the player can pick, as percentages of the base size.
const TEXT_STEPS := [100, 125, 150]

var _hold_to_confirm := false
var _text_scale := 100
var _path := ""


## Reads the saved options from a ConfigFile, if it exists, and remembers the path for the setters.
## A missing or malformed file keeps the current options.
func load_settings(path: String) -> void:
	_path = path
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return
	_hold_to_confirm = bool(config.get_value(SECTION, HOLD_KEY, false))
	var scale := int(config.get_value(SECTION, TEXT_KEY, 100))
	_text_scale = scale if TEXT_STEPS.has(scale) else 100


func holds_to_confirm() -> bool:
	return _hold_to_confirm


## Sets hold to confirm, emits `changed` when it differs, and saves it when a path was given.
func set_hold_to_confirm(on: bool) -> void:
	if on == _hold_to_confirm:
		return
	_hold_to_confirm = on
	changed.emit()
	_write(HOLD_KEY, _hold_to_confirm)


## The text size as a percentage of the base size: one of TEXT_STEPS.
func text_scale_percent() -> int:
	return _text_scale


## Sets the text size, ignores a size that is not in TEXT_STEPS, and saves it when a path was given.
func set_text_scale_percent(percent: int) -> void:
	if percent == _text_scale or not TEXT_STEPS.has(percent):
		return
	_text_scale = percent
	changed.emit()
	_write(TEXT_KEY, _text_scale)


## The next size in TEXT_STEPS, wrapping back to the first.
func next_text_scale_percent() -> int:
	return TEXT_STEPS[(TEXT_STEPS.find(_text_scale) + 1) % TEXT_STEPS.size()]


func _write(key: String, value: Variant) -> void:
	if _path.is_empty():
		return
	var config := ConfigFile.new()
	config.load(_path)
	config.set_value(SECTION, key, value)
	if config.save(_path) != OK:
		push_warning("UiOptions: cannot save settings to %s" % _path)
