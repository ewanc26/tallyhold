class_name MenuController
extends Control
## Owns the main menu and the pause menu, and the game commands their buttons run.
## The view supplies the settings and controls screens, so both menus can open them and get focus back.

signal new_game_requested
signal game_loaded
signal main_menu_visibility_changed(open: bool)

var save_path := "user://save.json"

var _core: Node
var _sfx: SfxPlayer
var _open_settings: Callable
var _open_remap: Callable
var _main_menu: MenuLayer
var _pause_menu: MenuLayer
var _suspended: MenuLayer


func _init(core: Node, sfx: SfxPlayer, open_settings: Callable, open_remap: Callable,
		save_path: String) -> void:
	_core = core
	_sfx = sfx
	_open_settings = open_settings
	_open_remap = open_remap
	self.save_path = save_path
	name = "menus"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_main_menu = MenuLayer.new(sfx, "main_menu", "TALLYHOLD", "Day by day, floor by floor.", [
		{"id": "continue", "label": "Continue"},
		{"id": "new_tower", "label": "New tower"},
		{"id": "settings", "label": "Settings"},
		{"id": "controls", "label": "Controls"},
		{"id": "quit", "label": "Quit"},
	], true)
	_main_menu.name = "main_menu_layer"
	add_child(_main_menu)
	_main_menu.action_requested.connect(_on_main_action)

	_pause_menu = MenuLayer.new(sfx, "pause_menu", "PAUSED", "The tower waits.", [
		{"id": "resume", "label": "Resume"},
		{"id": "save", "label": "Save game"},
		{"id": "load", "label": "Load game"},
		{"id": "settings", "label": "Settings"},
		{"id": "controls", "label": "Controls"},
		{"id": "main_menu", "label": "Main menu"},
	], false)
	_pause_menu.name = "pause_menu_layer"
	add_child(_pause_menu)
	_pause_menu.action_requested.connect(_on_pause_action)


func main_menu_open() -> bool:
	return _main_menu.visible


func pause_open() -> bool:
	return _pause_menu.visible


func open_main() -> void:
	_suspended = null
	_pause_menu.set_content_visible(true)
	_main_menu.set_enabled(&"continue", FileAccess.file_exists(save_path))
	main_menu_visibility_changed.emit(true)
	_main_menu.open(null)


func open_pause(return_focus: Control) -> void:
	_suspended = null
	_pause_menu.set_content_visible(true)
	_pause_menu.set_enabled(&"load", FileAccess.file_exists(save_path))
	_pause_menu.open(return_focus)


func close_pause() -> void:
	if _pause_menu.visible:
		_pause_menu.close()


## A Settings or Controls screen is about to cover the open menu; hide its panel without changing the backdrop.
func suspend_open_menu() -> void:
	if _suspended != null:
		return
	if _main_menu.visible:
		_suspended = _main_menu
	elif _pause_menu.visible:
		_suspended = _pause_menu
	if _suspended != null:
		_suspended.set_content_visible(false)


## The covering screen has closed: bring the menu panel back before focus returns to one of its actions.
func resume_open_menu() -> void:
	if _suspended != null:
		_suspended.set_content_visible(true)
		_suspended = null


func main_menu_button(id: StringName) -> Button:
	return _main_menu.button(id)


func pause_menu_button(id: StringName) -> Button:
	return _pause_menu.button(id)


func _on_main_action(action: StringName) -> void:
	match action:
		&"continue":
			_continue_game()
		&"new_tower":
			_close_main()
			new_game_requested.emit()
		&"settings":
			_open_settings.call(_main_menu.button(&"settings"))
		&"controls":
			_open_remap.call(_main_menu.button(&"controls"))
		&"quit":
			get_tree().quit()


func _on_pause_action(action: StringName) -> void:
	match action:
		&"resume":
			_pause_menu.close()
		&"save":
			_save_game()
		&"load":
			_load_game()
		&"settings":
			_open_settings.call(_pause_menu.button(&"settings"))
		&"controls":
			_open_remap.call(_pause_menu.button(&"controls"))
		&"main_menu":
			_pause_menu.close()
			open_main()


func _continue_game() -> void:
	if not FileAccess.file_exists(save_path):
		_main_menu.set_status("No saved tower yet.")
		_main_menu.set_enabled(&"continue", false)
		return
	_load_game()


func _save_game() -> void:
	var result: Dictionary = _core.SaveGame(save_path)
	if bool(result["accepted"]):
		_pause_menu.set_status("Game saved.")
		_pause_menu.set_enabled(&"load", true)
		_sfx.play(&"save")
	else:
		_pause_menu.set_status("Save failed (%s)." % result.get("reason", "error"))
		_sfx.play(&"ui_error")


func _load_game() -> void:
	var result: Dictionary = _core.LoadGame(save_path)
	if not bool(result["accepted"]):
		var message := "Load failed (%s)." % result.get("reason", "error")
		if _main_menu.visible:
			_main_menu.set_status(message)
		else:
			_pause_menu.set_status(message)
		_sfx.play(&"ui_error")
		return
	_sfx.play(&"load")
	_close_main()
	close_pause()
	game_loaded.emit()


func _close_main() -> void:
	_main_menu.close()
	main_menu_visibility_changed.emit(false)
