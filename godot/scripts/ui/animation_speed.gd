class_name AnimationSpeed
extends RefCounted
## The slow-animations option: when on, the elevator car and its doors run at SLOW_SCALE of normal speed.
## It is presentation only; the simulation's days and numbers never change. The setting is stored in the
## [animation] section of the settings file, and other sections are kept when it is written.

signal changed

const SECTION := "animation"
const KEY := "slow"
## Presentation timing, not a game rule, so it lives here rather than in data/.
const SLOW_SCALE := 0.5

var _slow := false
var _path := ""


## Reads the saved choice from a ConfigFile, if it exists, and remembers the path for set_slow().
## A missing or malformed file keeps the current choice.
func load_settings(path: String) -> void:
	_path = path
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return
	_slow = bool(config.get_value(SECTION, KEY, false))


func is_slow() -> bool:
	return _slow


## The factor applied to the elevator's timing: 1.0 at normal speed, SLOW_SCALE when slow.
func time_scale() -> float:
	return SLOW_SCALE if _slow else 1.0


## Sets the option, emits `changed` when it differs, and saves it when a path was given.
func set_slow(slow: bool) -> void:
	if slow == _slow:
		return
	_slow = slow
	changed.emit()
	_save()


func _save() -> void:
	if _path.is_empty():
		return
	var config := ConfigFile.new()
	config.load(_path)
	config.set_value(SECTION, KEY, _slow)
	if config.save(_path) != OK:
		push_warning("AnimationSpeed: cannot save settings to %s" % _path)
