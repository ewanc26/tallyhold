extends SceneTree
## Captures the menus for the README into a folder, with two populated save slots. It needs a display, so it
## cannot run under --headless.
##   godot --path godot -s res://scripts/tools/capture_menus.gd -- --out=/absolute/path/docs/screenshots
## It uses its own save and settings files and removes them afterwards, so the player's saves are untouched.

const MAIN_SCENE := "res://scenes/main/main.tscn"
const SETTINGS_PATH := "user://menu_capture_settings.cfg"
const SAVE_BASE := "user://menu_capture_save.json"

var _main: Node


func _initialize() -> void:
	var out_dir := _arg("--out")
	if out_dir == "":
		printerr("capture_menus: pass --out=<absolute directory>")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	_remove_slot_files()
	_remove_file(SETTINGS_PATH)

	root.size = Vector2i(1280, 720)
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	_main.set("settings_path", SETTINGS_PATH)
	_main.set("save_path", SAVE_BASE)
	root.add_child(_main)
	await _settle()

	var core: Node = _main.get_node("SimCore")
	_press("main_menu_new_tower_button")
	core.call("PlaceFloor", "home")
	core.call("EndDay")
	core.call("PlaceFloor", "park")
	core.call("EndDay")
	core.call("EndDay")

	# Two saved towers, so Continue is enabled and the slot screen has something to show.
	await _save_to_slot(1)
	core.call("EndDay")
	await _save_to_slot(2)
	_press("pause_menu_main_menu_button")
	await _settle()
	await _capture(out_dir, "main_menu")

	_press("main_menu_credits_button")
	await _settle()
	await _capture(out_dir, "credits")
	_press("credits_close_button")
	await _settle()

	_press("main_menu_load_button")
	await _settle()
	await _capture(out_dir, "save_slots")
	_press("save_slots_back_button")
	await _settle()

	_press("main_menu_continue_button")
	await _settle()
	_press("pause_button")
	await _settle()
	await _capture(out_dir, "pause_menu")

	_press("pause_menu_settings_button")
	await _settle()
	await _capture(out_dir, "settings")
	_press("remap_controls_button")
	await _settle()
	await _capture(out_dir, "controls")

	_remove_slot_files()
	_remove_file(SETTINGS_PATH)
	print("MENU_CAPTURE_DONE:", out_dir)
	quit(0)


func _save_to_slot(index: int) -> void:
	_press("pause_button")
	await _settle()
	_press("pause_menu_save_button")
	await _settle()
	_press("save_slot_%d_button" % index)
	await _settle()
	_press("pause_menu_resume_button")
	await _settle()


func _capture(out_dir: String, name: String) -> void:
	await _settle()
	var image := root.get_texture().get_image()
	if image.get_width() > 1280:
		image.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	var path := out_dir.path_join("%s.png" % name)
	var error := image.save_png(path)
	if error != OK:
		printerr("capture_menus: cannot write %s (%d)" % [path, error])
		quit(1)
		return
	print("CAPTURED:", path)


func _press(node_name: String) -> void:
	var button := _main.find_child(node_name, true, false) as Button
	if button == null:
		printerr("capture_menus: %s not found" % node_name)
		quit(1)
		return
	button.pressed.emit()


func _settle() -> void:
	for i in 3:
		await process_frame
	await create_timer(0.15).timeout


func _arg(prefix: String) -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(prefix + "="):
			return arg.trim_prefix(prefix + "=")
	return ""


func _remove_slot_files() -> void:
	var slots := SaveSlots.new(SAVE_BASE)
	for index in range(1, SaveSlots.SLOT_COUNT + 1):
		for suffix in ["", ".bak", ".tmp", ".corrupt"]:
			_remove_file(slots.path(index) + suffix)


func _remove_file(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
