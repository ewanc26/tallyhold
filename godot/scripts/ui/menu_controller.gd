class_name MenuController
extends Control
## Owns the main menu, the pause menu and the save-slot screen, and the game commands their buttons run.
## The view supplies the settings and controls screens, so both menus can open them and get focus back.

signal new_game_requested
signal game_loaded
signal main_menu_visibility_changed(open: bool)

var save_path := "user://save.json"

var _core: Node
var _sfx: SfxPlayer
var _open_settings: Callable
var _open_remap: Callable
var _slots: SaveSlots
var _main_menu: MenuLayer
var _pause_menu: MenuLayer
var _slot_screen: SaveSlotsLayer
var _slot_menu: MenuLayer
var _slot_opener: Control
var _credits: CreditsLayer
var _credits_menu: MenuLayer
var _suspended: MenuLayer


func _init(core: Node, sfx: SfxPlayer, open_settings: Callable, open_remap: Callable,
		save_path: String, options: UiOptions) -> void:
	_core = core
	_sfx = sfx
	_open_settings = open_settings
	_open_remap = open_remap
	self.save_path = save_path
	_slots = SaveSlots.new(save_path)
	name = "menus"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_main_menu = MenuLayer.new(sfx, "main_menu", "TALLYHOLD", "Day by day, floor by floor.", [
		{"id": "continue", "label": "Continue"},
		{"id": "new_tower", "label": "New tower"},
		{"id": "load", "label": "Load game"},
		{"id": "settings", "label": "Settings"},
		{"id": "controls", "label": "Controls"},
		{"id": "credits", "label": "Credits and support"},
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
		{"id": "credits", "label": "Credits and support"},
		{"id": "main_menu", "label": "Main menu"},
	], false)
	_pause_menu.name = "pause_menu_layer"
	add_child(_pause_menu)
	_pause_menu.action_requested.connect(_on_pause_action)

	# Added last, so it covers whichever menu opened it.
	_slot_screen = SaveSlotsLayer.new(sfx, _slots, options)
	add_child(_slot_screen)
	_slot_screen.slot_chosen.connect(_on_slot_chosen)
	_slot_screen.closed.connect(_on_slots_closed)

	_credits = CreditsLayer.new(sfx)
	add_child(_credits)
	_credits.closed.connect(_on_credits_closed)


func main_menu_open() -> bool:
	return _main_menu.visible


func pause_open() -> bool:
	return _pause_menu.visible


func slots_open() -> bool:
	return _slot_screen.visible


func credits_open() -> bool:
	return _credits.visible


func open_main() -> void:
	_suspended = null
	_pause_menu.set_content_visible(true)
	var newest := _slots.newest()
	_main_menu.set_enabled(&"continue", newest >= 0)
	_main_menu.set_enabled(&"load", newest >= 0)
	main_menu_visibility_changed.emit(true)
	_main_menu.open(null)


func open_pause(return_focus: Control) -> void:
	_suspended = null
	_pause_menu.set_content_visible(true)
	_pause_menu.set_enabled(&"load", _slots.newest() >= 0)
	_pause_menu.open(return_focus)


func close_pause() -> void:
	if _pause_menu.visible:
		_pause_menu.close()


func close_slots() -> void:
	if _slot_screen.visible:
		_slot_screen.back()


func close_credits() -> void:
	if _credits.visible:
		_credits.close()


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
		&"load":
			_open_slots(SaveSlotsLayer.LOAD_MODE, _main_menu, _main_menu.button(&"load"))
		&"settings":
			_open_settings.call(_main_menu.button(&"settings"))
		&"controls":
			_open_remap.call(_main_menu.button(&"controls"))
		&"credits":
			_open_credits(_main_menu, _main_menu.button(&"credits"))
		&"quit":
			get_tree().quit()


func _on_pause_action(action: StringName) -> void:
	match action:
		&"resume":
			_pause_menu.close()
		&"save":
			_open_slots(SaveSlotsLayer.SAVE_MODE, _pause_menu, _pause_menu.button(&"save"))
		&"load":
			_open_slots(SaveSlotsLayer.LOAD_MODE, _pause_menu, _pause_menu.button(&"load"))
		&"settings":
			_open_settings.call(_pause_menu.button(&"settings"))
		&"controls":
			_open_remap.call(_pause_menu.button(&"controls"))
		&"credits":
			_open_credits(_pause_menu, _pause_menu.button(&"credits"))
		&"main_menu":
			_pause_menu.close()
			open_main()


## The menu panel steps aside for the credits screen, the same way it does for the slot screen.
func _open_credits(menu: MenuLayer, opener: Control) -> void:
	_credits_menu = menu
	menu.set_content_visible(false)
	_credits.open(opener)


## Closing the screen brings its menu back and returns focus to the action that opened it.
func _on_credits_closed() -> void:
	if _credits_menu == null:
		return
	_credits_menu.set_content_visible(true)
	var opener := _credits.return_focus()
	if is_instance_valid(opener) and opener.is_visible_in_tree():
		opener.grab_focus()
	_credits_menu = null


## The menu panel steps aside for the slot screen, the same way it does for Settings and Controls.
func _open_slots(mode: String, menu: MenuLayer, opener: Control) -> void:
	_slot_menu = menu
	_slot_opener = opener
	menu.set_content_visible(false)
	_slot_screen.open(mode)


## Closing the screen brings its menu back and returns focus to the action that opened it.
func _on_slots_closed() -> void:
	if _slot_menu == null:
		return
	_slot_menu.set_content_visible(true)
	if is_instance_valid(_slot_opener) and _slot_opener.is_visible_in_tree():
		_slot_opener.grab_focus()
	# Deleting the last save leaves both Load game actions with nothing to open.
	var any := _slots.newest() >= 0
	_main_menu.set_enabled(&"continue", any)
	_main_menu.set_enabled(&"load", any)
	_pause_menu.set_enabled(&"load", any)
	_slot_menu = null
	_slot_opener = null


## A game is about to replace the menus, so the slot screen closes without resuming one behind it.
func _finish_slots() -> void:
	_slot_menu = null
	_slot_opener = null
	_slot_screen.close()


func _on_slot_chosen(index: int) -> void:
	if _slot_screen.mode() == SaveSlotsLayer.SAVE_MODE:
		_save_game(index)
	else:
		_load_game(index)


func _continue_game() -> void:
	var newest := _slots.newest()
	if newest < 0:
		_main_menu.set_status("No saved tower yet.")
		_main_menu.set_enabled(&"continue", false)
		return
	_load_game(newest)


func _save_game(index: int) -> void:
	var result: Dictionary = _core.SaveGame(_slots.path(index))
	if bool(result["accepted"]):
		_slot_screen.close()
		_pause_menu.set_enabled(&"load", true)
		_pause_menu.set_status("Saved to slot %d." % index)
		_sfx.play(&"save")
	else:
		_slot_screen.set_status("Save failed (%s)." % result.get("reason", "error"))
		_sfx.play(&"ui_error")


func _load_game(index: int) -> void:
	var result: Dictionary = _core.LoadGame(_slots.path(index))
	if not bool(result["accepted"]):
		var message := "Load failed (%s)." % result.get("reason", "error")
		if _slot_screen.visible:
			_slot_screen.set_status(message)
		elif _main_menu.visible:
			_main_menu.set_status(message)
		else:
			_pause_menu.set_status(message)
		_sfx.play(&"ui_error")
		return
	_sfx.play(&"load")
	_finish_slots()
	_close_main()
	close_pause()
	game_loaded.emit()


func _close_main() -> void:
	_main_menu.close()
	main_menu_visibility_changed.emit(false)
