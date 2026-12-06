class_name BuildKinds
extends RefCounted
## The buildable floor and shop kinds, read from data: balance floor names first, then shop files, each sorted.
## A missing or unreadable balance file still leaves the shops, and an empty result falls back to home.

static func discover() -> Array[String]:
	var kinds: Array[String] = []
	var root := ProjectSettings.globalize_path("res://").path_join("../data").simplify_path()
	var balance_path := root.path_join("balance/spike.json")
	if FileAccess.file_exists(balance_path):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(balance_path))
		if typeof(parsed) == TYPE_DICTIONARY:
			var floors: Variant = (parsed as Dictionary).get("floors", {})
			if typeof(floors) == TYPE_DICTIONARY:
				var floor_names := (floors as Dictionary).keys()
				floor_names.sort()
				for name in floor_names:
					kinds.append(str(name))

	var shops_dir := root.path_join("shops")
	var shop_names: Array[String] = []
	for file_name in DirAccess.get_files_at(shops_dir):
		if file_name.ends_with(".json"):
			shop_names.append(file_name.trim_suffix(".json"))
	shop_names.sort()
	for name in shop_names:
		if not kinds.has(name):
			kinds.append(name)

	if kinds.is_empty():
		kinds.append("home")
	return kinds
