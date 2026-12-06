class_name SaveSlots
extends RefCounted
## The save slots the menus offer. Slot 1 is the base save path, so an existing save keeps working, and the later
## slots sit beside it. A summary reads only the save header fields the menu shows; the game load validates the rest.

const SLOT_COUNT := 3


var _base_path: String


func _init(base_path: String) -> void:
	_base_path = base_path


## The file for a slot, numbered from 1. Slot 1 is the base path itself, and later slots add _2, _3 before the
## extension, so the save a previous version wrote is still slot 1.
func path(index: int) -> String:
	if index <= 1:
		return _base_path
	var dot := _base_path.rfind(".")
	var slash := _base_path.rfind("/")
	if dot <= slash:
		return "%s_%d" % [_base_path, index]
	return "%s_%d%s" % [_base_path.substr(0, dot), index, _base_path.substr(dot, _base_path.length() - dot)]


## True when the slot has a save or the backup of one, so a load has something to try.
func has_save(index: int) -> bool:
	var slot_path := path(index)
	return FileAccess.file_exists(slot_path) or FileAccess.file_exists(slot_path + ".bak")


## Removes a slot's save, backup and temporary files. True when nothing of the slot remains.
func remove(index: int) -> bool:
	var slot_path := path(index)
	for suffix in ["", ".bak", ".tmp", ".corrupt"]:
		var target: String = slot_path + String(suffix)
		if not FileAccess.file_exists(target):
			continue
		if DirAccess.remove_absolute(ProjectSettings.globalize_path(target)) != OK:
			return false
	return not FileAccess.file_exists(slot_path) and not FileAccess.file_exists(slot_path + ".bak")


## The slot's menu line: its day and coins when the main save reads, and whether it is empty or damaged otherwise.
func summary(index: int) -> Dictionary:
	var slot_path := path(index)
	var result := {
		"slot": index,
		"path": slot_path,
		"exists": false,
		"readable": false,
		"backup": FileAccess.file_exists(slot_path + ".bak"),
		"day": 0,
		"coins": 0,
		"saved_at": "",
	}
	if not FileAccess.file_exists(slot_path):
		return result
	result["exists"] = true
	var text := FileAccess.get_file_as_string(slot_path).strip_edges()
	# A truncated file is reported as damaged without going through the JSON parser and logging an engine error.
	if not text.begins_with("{") or not text.ends_with("}"):
		return result
	var data: Variant = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY:
		return result
	result["readable"] = true
	result["day"] = int(data.get("day", 0))
	result["coins"] = int(data.get("coins", 0))
	var modified := FileAccess.get_modified_time(slot_path)
	if modified > 0:
		result["saved_at"] = Time.get_date_string_from_unix_time(modified)
	return result


## The slot Continue opens: the one written most recently, or -1 when no slot has a readable save. A damaged main
## save with a backup still counts, because the load falls back to it. When two slots share a modification time, the
## lower slot wins, so the choice is stable.
func newest() -> int:
	var best := -1
	var best_time := -1
	for index in range(1, SLOT_COUNT + 1):
		var save := summary(index)
		var readable := bool(save["readable"])
		if not readable and not bool(save["backup"]):
			continue
		var slot_path := String(save["path"])
		var modified := FileAccess.get_modified_time(slot_path if readable else slot_path + ".bak")
		if modified > best_time:
			best_time = modified
			best = index
	return best
