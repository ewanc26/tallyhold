extends SceneTree
## Headless smoke test for the C#-to-GDScript boundary and the controller bindings.
## Run: godot --headless --path godot -s res://tests/smoke_boundary.gd ; echo $?
## Exit code 0 means pass. Timings are printed for information only and are not asserted.

const MAIN_SCENE := "res://scenes/main/main.tscn"
const SNAPSHOT_CALLS := 1000
const END_DAY_CALLS := 200
const TEST_SETTINGS := "user://smoke_settings.cfg"
const TEST_SAVE := "user://smoke_menu_save.json"
const TEST_SUPPORT := "user://smoke_support_notice.cfg"

var _failures: Array[String] = []


func _initialize() -> void:
	await process_frame
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	_remove_saves(TEST_SETTINGS)
	var seed := SfxPlayer.new()
	root.add_child(seed)
	seed.load_settings(TEST_SETTINGS)
	seed.set_muted(true)
	seed.set_volume_percent(40)
	seed.save_settings()
	root.remove_child(seed)
	seed.free()
	main.set("settings_path", TEST_SETTINGS)
	main.set("save_path", TEST_SAVE)
	_remove_slot_saves(TEST_SAVE)
	root.add_child(main)
	await process_frame
	var core: Node = main.get_node("SimCore")

	InputDefaults.install()
	_check_controller_bindings()
	_check_default_bindings_file()
	_check_input_bindings()
	_check_staffing_boundary()
	await _check_menus(main)
	await _check_support_notice(main)

	core.NewGame(1)
	var floor_result: Dictionary = core.PlaceFloor("home")
	_check(floor_result["accepted"] == true, "home floor is accepted with starting coins")

	var received: Array = []
	core.DayResolved.connect(func(payload: Dictionary) -> void: received.append(payload))
	core.EndDay()

	_check(received.size() == 1, "EndDay emits exactly one DayResolved signal")
	if received.size() == 1:
		var payload: Dictionary = received[0]
		_check(payload.has("day") and payload.has("report") and payload.has("snapshot"),
			"payload has day, report and snapshot")
		_check(payload["snapshot"]["day"] == 1, "snapshot shows day 1 after one day")

	var summary := main.find_child("message_label", true, false) as StatusLine
	_check(summary != null and summary.text().begins_with("Day 1 ended:"),
		"a resolved day shows a status summary")
	_check(summary != null and summary.text().contains("elevator trip")
		and summary.text().contains("coins earned"),
		"the day summary names trips and income")
	_check(DaySummary.format({"elevator_trips": 1, "arrivals": 1, "departures": 0, "income": 1}, 4)
		== "Day 4 ended: 1 elevator trip, 1 arrival, 0 departures, 1 coin earned.",
		"the day summary pluralises its counts")
	_check(DaySummary.format({"elevator_trips": 1, "arrivals": 0, "departures": 0, "income": 9,
			"expenses": 5, "shortfall": 0}, 4) == "Day 4 ended: 1 elevator trip, 0 arrivals, 0 departures, 9 coins earned, 5 coins upkeep.",
		"the day summary names the day's upkeep")
	_check(DaySummary.format({"elevator_trips": 1, "arrivals": 0, "departures": 0, "income": 0,
			"expenses": 5, "shortfall": 2}, 4).ends_with("residents are less content."),
		"the day summary warns when upkeep was not fully paid")
	_check(DaySummary.format({"elevator_trips": 1, "arrivals": 0, "departures": 0, "income": 0,
			"residents_without_rent": 2}, 4).ends_with("2 residents paid no rent: they are below the rent threshold."),
		"the day summary says how many residents paid no rent")
	_check(DaySummary.format({"elevator_trips": 1, "arrivals": 0, "departures": 0, "income": 0,
			"residents_without_rent": 1}, 4).ends_with("1 resident paid no rent: they are below the rent threshold."),
		"the day summary names a single resident who paid no rent")

	_check_rent_command(core)
	_check_debug_diagnostics(main, core)
	await _check_debug_editing(main, core)
	_check(main.is_inside_tree(), "scene is in the tree")
	_check(not _focus_is_null(main), "a button has focus for gamepad navigation")
	_check_floor_kinds(main)
	await _check_focus_neighbours(main)
	_check_focus_restore(main, core)
	_check_hold_to_confirm()
	_check_animation_clips()
	_check_lobby_and_park(main)
	_check_elevator_visits()
	_check_elevator_no_jump()
	_check_tall_shaft_travel()
	_check_elevator_speed()
	_check_save_and_load(main)
	_check_sound_effects()
	_check_sound_settings()
	_check_slow_animations()
	_check_hold_to_confirm_option()
	_check_text_scale()
	_check_room_backgrounds()
	_check_commute()
	_check_settings_scroll()
	_check_action_costs()
	_check_build_picker()
	_check_rent_lever()
	_check_elevator_levers()
	_check_header_readout()
	_check_demand_readout()
	_check_budget_readout()
	_check_status_tone()
	_check_resident_mood()
	_check_floor_edges()
	_check_settings_panel(main)
	_check_remap_panel(main)
	_check_window_settings(main)
	_remove_saves(TEST_SETTINGS)
	_remove_slot_saves(TEST_SAVE)

	_measure_crossing()

	if _failures.is_empty():
		print("[smoke] PASS")
		quit(0)
	else:
		for f in _failures:
			printerr("[smoke] FAIL: ", f)
		quit(1)


func _check_controller_bindings() -> void:
	_check(_has_joypad_event(&"ui_accept"), "ui_accept has a gamepad binding")
	_check(_has_joypad_event(&"ui_left"), "ui_left has a gamepad binding")
	_check(_has_joypad_event(&"ui_right"), "ui_right has a gamepad binding")
	_check(_has_joypad_event(&"end_day"), "end_day has a gamepad binding")
	_check(_has_joypad_event(&"open_settings"), "open_settings has a gamepad binding")
	_check(_has_joypad_event(&"toggle_fullscreen"), "toggle_fullscreen has a gamepad binding")
	_check(_has_joypad_event(&"toggle_debug"), "toggle_debug has a gamepad binding")
	var debug_hint := InputDefaults.hint(&"toggle_debug")
	_check(debug_hint.contains("F3") and debug_hint.contains("R3"),
		"the debug shortcut names F3 and R3")
	var fullscreen_hint := InputDefaults.hint(&"toggle_fullscreen")
	_check(fullscreen_hint.contains("F11") and fullscreen_hint.contains("Back"),
		"the fullscreen shortcut names F11 and Back")


## Overrides round-trip through the shared settings file, a duplicate input is rejected, and reset removes them.
func _check_input_bindings() -> void:
	var path := "user://smoke_bindings.cfg"
	_remove_saves(path)
	var seeded := ConfigFile.new()
	seeded.set_value("sound", "volume", 55)
	seeded.save(path)

	var bindings := InputBindings.new(path)
	bindings.install()
	_check(bindings.hint(&"end_day") == "E / RB", "bindings hints come from the defaults")
	var q_key := InputEventParser.keyboard_event("Q")
	var result: Dictionary = bindings.rebind("end_day", "keyboard", 0, q_key)
	_check(result["accepted"] == true and bindings.hint(&"end_day") == "Q / RB",
		"a keyboard rebind updates its hint")
	_check(InputMap.action_has_event(&"end_day", q_key), "a keyboard rebind updates the InputMap")
	var stored := ConfigFile.new()
	stored.load(path)
	var saved_names: PackedStringArray = stored.get_value("input", "end_day_keyboard", PackedStringArray())
	_check(saved_names.size() == 1 and saved_names[0] == "Q", "a keyboard rebind is saved")
	_check(int(stored.get_value("sound", "volume", 0)) == 55, "saving bindings keeps the sound section")

	var pad_result: Dictionary = bindings.rebind("end_day", "gamepad", 0, InputEventParser.gamepad_event("x"))
	_check(pad_result["accepted"] == true and bindings.hint(&"end_day") == "Q / X",
		"a gamepad rebind updates its hint")
	var conflict: Dictionary = bindings.rebind("end_day", "gamepad", 0, InputEventParser.gamepad_event("back"))
	_check(conflict["accepted"] == false and String(conflict["action"]) == "toggle_fullscreen",
		"an input already bound to another action is rejected")
	var duplicate: Dictionary = bindings.rebind("ui_accept", "keyboard", 0, InputEventParser.keyboard_event("Space"))
	_check(duplicate["accepted"] == false, "a duplicate binding in the same action is rejected")

	var reloaded := InputBindings.new(path)
	reloaded.install()
	_check(reloaded.hint(&"end_day") == "Q / X", "saved overrides load on launch")
	reloaded.reset()
	_check(reloaded.hint(&"end_day") == "E / RB" and not InputMap.action_has_event(&"end_day", q_key),
		"reset restores the default bindings")
	var after_reset := ConfigFile.new()
	after_reset.load(path)
	_check(not after_reset.has_section("input") and int(after_reset.get_value("sound", "volume", 0)) == 55,
		"reset removes the overrides and keeps other settings")
	_remove_saves(path)


## Every action the bindings file names must have gamepad and keyboard events in the file and in the InputMap,
## every name must parse, and installing twice must not duplicate events.
func _check_default_bindings_file() -> void:
	var actions: Dictionary = InputDefaults.load_bindings().get("actions", {})
	_check(not actions.is_empty(), "default_bindings.json loads and names actions")
	for action_name in actions:
		var entry: Dictionary = actions[action_name]
		var gamepad: Array = entry.get("gamepad", [])
		var keyboard: Array = entry.get("keyboard", [])
		_check(not gamepad.is_empty(), "%s has at least one gamepad event in the file" % action_name)
		_check(not keyboard.is_empty(), "%s has at least one keyboard event in the file" % action_name)
		_check(_has_joypad_event(StringName(action_name)), "%s has a gamepad event in the InputMap" % action_name)
		_check(_has_keyboard_event(StringName(action_name)), "%s has a keyboard event in the InputMap" % action_name)
		for event_name in gamepad:
			_check(InputEventParser.gamepad_event(str(event_name)) != null, "gamepad name '%s' parses" % event_name)
		for event_name in keyboard:
			_check(InputEventParser.keyboard_event(str(event_name)) != null, "keyboard name '%s' parses" % event_name)
	_check(InputDefaults.hold_to_confirm_ms() > 0, "holdToConfirmMs is read from data and is positive")

	var before := InputMap.action_get_events(&"end_day").size()
	InputDefaults.install()
	_check(InputMap.action_get_events(&"end_day").size() == before, "installing bindings twice adds no duplicate events")


## The game opens on the main menu, its Settings and Controls screens return focus, New tower starts play, the pause
## menu saves to and loads from the chosen slot, and Continue opens the newest save. Every menu action is focusable.
func _check_menus(main: Node) -> void:
	await process_frame
	var main_menu := main.find_child("main_menu_layer", true, false) as Control
	var pause_menu := main.find_child("pause_menu_layer", true, false) as Control
	var pause_button := main.find_child("pause_button", true, false) as Button
	var continue_button := main.find_child("main_menu_continue_button", true, false) as Button
	var new_tower := main.find_child("main_menu_new_tower_button", true, false) as Button
	var main_load := main.find_child("main_menu_load_button", true, false) as Button
	var menu_settings := main.find_child("main_menu_settings_button", true, false) as Button
	var menu_controls := main.find_child("main_menu_controls_button", true, false) as Button
	var resume := main.find_child("pause_menu_resume_button", true, false) as Button
	var save := main.find_child("pause_menu_save_button", true, false) as Button
	var load_button := main.find_child("pause_menu_load_button", true, false) as Button
	var to_main := main.find_child("pause_menu_main_menu_button", true, false) as Button
	var pause_status := main.find_child("pause_menu_status_label", true, false) as Label
	var slots_screen := main.find_child("save_slots_layer", true, false) as Control
	var slots_title := main.find_child("save_slots_title", true, false) as Label
	var slots_status := main.find_child("save_slots_status_label", true, false) as Label
	var slot1 := main.find_child("save_slot_1_button", true, false) as Button
	var slot2 := main.find_child("save_slot_2_button", true, false) as Button
	var slot3 := main.find_child("save_slot_3_button", true, false) as Button
	var slots_back := main.find_child("save_slots_back_button", true, false) as Button
	var confirm_button := main.find_child("save_slots_confirm_button", true, false) as Button
	var cancel_button := main.find_child("save_slots_cancel_button", true, false) as Button
	var delete_button := main.find_child("save_slots_delete_button", true, false) as Button
	var settings := main.find_child("settings_layer", true, false) as Control
	var settings_close := main.find_child("settings_close_button", true, false) as Button
	var remap := main.find_child("remap_layer", true, false) as Control
	var controls_close := main.find_child("controls_close_button", true, false) as Button
	_check(main_menu != null and pause_menu != null and pause_button != null and continue_button != null
		and new_tower != null and main_load != null and menu_settings != null and menu_controls != null
		and resume != null and save != null and load_button != null and to_main != null and pause_status != null
		and slots_screen != null and slots_title != null and slots_status != null and slot1 != null
		and slot2 != null and slot3 != null and slots_back != null
		and confirm_button != null and cancel_button != null and delete_button != null and settings != null
		and settings_close != null and remap != null and controls_close != null,
		"the main and pause menus expose their controls")
	if main_menu == null or pause_menu == null or pause_button == null or continue_button == null \
			or new_tower == null or main_load == null or menu_settings == null or menu_controls == null \
			or resume == null or save == null or load_button == null or to_main == null or pause_status == null \
			or slots_screen == null or slots_title == null or slots_status == null or slot1 == null \
			or slot2 == null or slot3 == null or slots_back == null \
			or confirm_button == null or cancel_button == null or delete_button == null or settings == null \
			or settings_close == null or remap == null or controls_close == null:
		return

	var slots := SaveSlots.new(String(main.get("save_path")))
	_check(SaveSlots.SLOT_COUNT == 3 and slots.path(1) == String(main.get("save_path"))
		and slots.path(2) == "user://smoke_menu_save_2.json" and slots.path(3) == "user://smoke_menu_save_3.json",
		"save slots use the base path first and add numbered files beside it")

	_check(main_menu.visible and not pause_menu.visible, "the game opens on the main menu")
	_check(continue_button.disabled, "Continue is disabled when there is no save")
	_check(main_load.disabled, "main Load game is disabled when there is no save")
	_check(new_tower.has_focus(), "the main menu focuses its first enabled action")
	await _check_credits(main)
	_check(not pause_button.is_visible_in_tree(), "the game is hidden behind the main menu")
	await _check_focus_neighbours(main)

	menu_settings.pressed.emit()
	_check(settings.visible, "the main menu opens Settings")
	settings_close.pressed.emit()
	_check(not settings.visible and menu_settings.has_focus(),
		"closing Settings returns focus to the main menu")
	menu_controls.pressed.emit()
	_check(remap.visible and not settings.visible, "the main menu opens Controls")
	controls_close.pressed.emit()
	_check(not remap.visible and menu_controls.has_focus(),
		"closing Controls returns focus to the main menu")

	var core: Node = main.get_node("SimCore")
	var day_before: int = int(core.Snapshot()["day"])
	_press_action(main, &"end_day")
	_check(int(core.Snapshot()["day"]) == day_before, "game actions are blocked while the main menu is open")

	new_tower.pressed.emit()
	_check(not main_menu.visible and pause_button.is_visible_in_tree(),
		"New tower starts play and reveals the game")
	_check(not _focus_is_null(main), "starting a tower leaves focus on a game action")

	pause_button.pressed.emit()
	_check(pause_menu.visible and resume.has_focus(), "the Pause button opens the pause menu on Resume")
	_check(load_button.disabled, "pause Load game is disabled when there is no save")
	var pause_credits := main.find_child("pause_menu_credits_button", true, false) as Button
	var credits_layer := main.find_child("credits_layer", true, false) as Control
	var credits_close := main.find_child("credits_close_button", true, false) as Button
	_check(pause_credits != null and credits_layer != null and credits_close != null,
		"the pause menu exposes the credits screen")
	if pause_credits != null and credits_layer != null and credits_close != null:
		pause_credits.pressed.emit()
		var credits_focus := main.get_viewport().gui_get_focus_owner()
		_check(credits_layer.visible and credits_focus != null and credits_layer.is_ancestor_of(credits_focus),
			"the pause menu opens the credits screen on a focusable action")
		credits_close.pressed.emit()
		_check(not credits_layer.visible and pause_menu.visible and pause_credits.has_focus(),
			"closing the credits screen returns focus to the pause menu")
	save.pressed.emit()
	_check(slots_screen.visible and slots_title.text == "Save game", "pause Save game opens the slots")
	_check(slot1.has_focus() and slot3.text.contains("Empty"),
		"the slot screen focuses the first slot and names an empty one")
	slot1.pressed.emit()
	_check(not slots_screen.visible and pause_menu.visible, "choosing a save slot closes the slot screen")
	_check(save.has_focus(), "the slot screen returns focus to Save game")
	_check(FileAccess.file_exists(slots.path(1)), "Save game writes the chosen slot")
	_check(pause_status.text == "Saved to slot 1." and not load_button.disabled,
		"Save game confirms the slot and enables Load game")
	var slot1_day := int(slots.summary(1)["day"])

	resume.pressed.emit()
	core.EndDay()
	var slot2_day := int(core.Snapshot()["day"])
	pause_button.pressed.emit()
	save.pressed.emit()
	slot2.pressed.emit()
	_check(FileAccess.file_exists(slots.path(2)) and int(slots.summary(2)["day"]) == slot2_day,
		"a second save slot writes its own file")

	# Saving over an occupied slot asks first, and Cancel leaves the save alone.
	resume.pressed.emit()
	core.EndDay()
	var overwrite_day := int(core.Snapshot()["day"])
	pause_button.pressed.emit()
	save.pressed.emit()
	slot1.pressed.emit()
	_check(slots_screen.visible and confirm_button.is_visible_in_tree() and confirm_button.text == "Overwrite",
		"a save over an occupied slot asks to overwrite")
	_check(int(slots.summary(1)["day"]) == slot1_day, "the overwrite prompt does not write the save")
	cancel_button.pressed.emit()
	_check(not confirm_button.is_visible_in_tree() and slot1.has_focus()
		and int(slots.summary(1)["day"]) == slot1_day,
		"Cancel returns to the slots without overwriting")
	slot1.pressed.emit()
	confirm_button.pressed.emit()
	_check(not slots_screen.visible, "Overwrite writes the slot and closes the slots")
	_check(int(slots.summary(1)["day"]) == overwrite_day, "Overwrite writes the current day")
	_check(pause_status.text == "Saved to slot 1.", "Overwrite confirms the slot")
	slot1_day = int(slots.summary(1)["day"])

	# Escape also leaves the prompt before it closes the slots.
	resume.pressed.emit()
	pause_button.pressed.emit()
	save.pressed.emit()
	slot2.pressed.emit()
	_press_action(main, &"ui_cancel")
	_check(slots_screen.visible and not confirm_button.is_visible_in_tree() and slot2.has_focus(),
		"cancel leaves the overwrite prompt for the slot list")
	slots_back.pressed.emit()
	_check(not slots_screen.visible and pause_menu.visible, "Back closes the slots after cancelling")

	# Loading a slot from the pause menu restores exactly that slot.
	load_button.pressed.emit()
	_check(slots_screen.visible and slots_title.text == "Load game", "pause Load game opens the slots to load")
	_check(slot3.disabled and not slot1.disabled, "empty slots are not offered to load")
	_check(slot2.text.contains("Day %d" % slot2_day), "a populated slot shows its day")
	slot1.pressed.emit()
	_check(not pause_menu.visible and not slots_screen.visible and pause_button.is_visible_in_tree(),
		"loading a slot starts play")
	_check(int(core.Snapshot()["day"]) == slot1_day, "loading a slot restores that slot's day")
	_check(not _focus_is_null(main), "loading a slot leaves focus on a game action")

	# Back leaves the slots and the menu as they were, and cancel only closes the slots.
	pause_button.pressed.emit()
	load_button.pressed.emit()
	slots_back.pressed.emit()
	_check(pause_menu.visible and load_button.has_focus(), "Back returns to the action that opened the slots")
	load_button.pressed.emit()
	_press_action(main, &"ui_cancel")
	_check(pause_menu.visible and not slots_screen.visible, "cancel closes the slot screen, not the pause menu")
	_press_action(main, &"ui_cancel")
	_check(not pause_menu.visible and pause_button.has_focus(), "cancel closes the pause menu")

	# Load game from the main menu, then Continue picks the newest slot.
	pause_button.pressed.emit()
	to_main.pressed.emit()
	_check(main_menu.visible and not pause_menu.visible, "Main menu leaves the pause menu for the main menu")
	_check(not continue_button.disabled and not main_load.disabled,
		"Continue and Load game are enabled once a save exists")
	main_load.pressed.emit()
	_check(slots_screen.visible and slots_title.text == "Load game", "main menu Load game opens the slots")
	slot2.pressed.emit()
	_check(not main_menu.visible and int(core.Snapshot()["day"]) == slot2_day,
		"main menu Load game loads the chosen slot")

	pause_button.pressed.emit()
	to_main.pressed.emit()
	var newest := slots.newest()
	var newest_day := int(slots.summary(newest)["day"])
	continue_button.pressed.emit()
	_check(not main_menu.visible and pause_button.is_visible_in_tree(),
		"Continue loads the newest save and starts play")
	_check(int(core.Snapshot()["day"]) == newest_day, "Continue opens the most recently written slot")
	_check(not _focus_is_null(main), "Continue leaves focus on a game action")

	# A damaged slot reports on the slot screen instead of starting a game.
	var damaged := FileAccess.open(slots.path(3), FileAccess.WRITE)
	damaged.store_string("{ truncated")
	damaged.close()
	pause_button.pressed.emit()
	load_button.pressed.emit()
	_check(slot3.text.contains("Damaged"), "a damaged save says so in the slot list")
	_check(slots.newest() != 3, "Continue skips a damaged slot with no backup")
	slot3.pressed.emit()
	_check(slots_screen.visible and slots_status.text.contains("Load failed"),
		"a failed slot load is reported in place")
	slots_back.pressed.emit()
	resume.pressed.emit()

	# Deleting a save asks first. Cancel keeps it; Delete removes the slot and its backup.
	pause_button.pressed.emit()
	load_button.pressed.emit()
	delete_button.pressed.emit()
	_check(slots_title.text == "Delete a save", "Delete a save opens the delete list")
	slot2.pressed.emit()
	_check(confirm_button.is_visible_in_tree() and confirm_button.text == "Delete",
		"deleting a slot asks first")
	cancel_button.pressed.emit()
	_check(not confirm_button.is_visible_in_tree() and slot2.has_focus()
		and FileAccess.file_exists(slots.path(2)),
		"Cancel returns to the delete list without deleting")
	slot2.pressed.emit()
	confirm_button.pressed.emit()
	_check(not FileAccess.file_exists(slots.path(2)) and not FileAccess.file_exists(slots.path(2) + ".bak"),
		"Delete removes the slot and its backup")
	_check(slots_status.text == "Deleted slot 2." and slot2.disabled,
		"Delete confirms and leaves the slot empty")
	slots_back.pressed.emit()
	_check(slots_title.text == "Load game" and delete_button.has_focus(),
		"Back returns the delete list to the slot list")
	slots_back.pressed.emit()
	_check(not slots_screen.visible and pause_menu.visible and load_button.has_focus(),
		"Back closes the slot list and returns focus to Load game")

	# Deleting every save leaves both menus without a load target.
	load_button.pressed.emit()
	delete_button.pressed.emit()
	slot1.pressed.emit()
	confirm_button.pressed.emit()
	_check(not FileAccess.file_exists(slots.path(1)), "Delete removes the last readable save")
	_check(slots_title.text == "Delete a save", "the delete list stays while a save is left")
	slot3.pressed.emit()
	confirm_button.pressed.emit()
	_check(not FileAccess.file_exists(slots.path(3)), "Delete removes a damaged save")
	_check(slots_title.text == "Load game" and slot1.disabled and slot2.disabled and slot3.disabled,
		"with no saves left the slot list returns empty")
	_check(delete_button.disabled, "Delete a save is disabled when no save is left")
	slots_back.pressed.emit()
	_check(pause_menu.visible and load_button.disabled, "deleting every save disables Load game")
	resume.pressed.emit()


## Debug builds show a persistent banner and a read-only diagnostics panel. The toggle opens and closes it, its
## text names the state, residents, shops, elevator, day hashes, rule firings and events, and a new game clears
## the recorded history.
func _check_debug_diagnostics(main: Node, core: Node) -> void:
	_check(OS.is_debug_build(), "the smoke run is a debug build")
	var overlay := main.find_child("debug_overlay", true, false) as Control
	var banner := main.find_child("debug_banner_label", true, false) as Label
	var panel := main.find_child("debug_overlay_panel", true, false) as Control
	var text := main.find_child("debug_text_label", true, false) as Label
	_check(overlay != null and banner != null and panel != null and text != null,
		"a debug build has the diagnostics overlay and its banner")
	if overlay == null or banner == null or panel == null or text == null:
		return

	_check(banner.is_visible_in_tree() and banner.text.contains("DEBUG"),
		"the debug build shows a persistent banner")
	_check(not panel.visible, "the diagnostics panel starts closed")
	_press_action(overlay, &"toggle_debug")
	_check(panel.visible, "the debug toggle opens the diagnostics panel")

	_check(DebugOverlay.diagnostics_font_size(Vector2i(1024, 576), Vector2i(1280, 720)) == 15,
		"diagnostics text grows in a smaller window")
	_check(DebugOverlay.diagnostics_font_size(Vector2i(800, 450), Vector2i(1280, 720)) == 19,
		"diagnostics text grows further as the window shrinks")
	_check(DebugOverlay.diagnostics_font_size(Vector2i(1280, 720), Vector2i(1280, 720)) == 12,
		"diagnostics text keeps its base size at the base window")
	var font_window := main.get_window()
	var font_expected := DebugOverlay.diagnostics_font_size(font_window.size, font_window.content_scale_size)
	_check(text.get_theme_font_size("font_size") == font_expected,
		"the diagnostics label matches the window scale (window %s, font %d, expected %d)" % [
			font_window.size, text.get_theme_font_size("font_size"), font_expected])

	var data: Dictionary = core.Diagnostics()
	_check(int(data["schema_version"]) == 1, "diagnostics carry a schema version")
	_check(data.has("day") and data.has("state_hash") and data.has("residents") and data.has("shops")
		and data.has("offices") and data.has("elevator") and data.has("day_hashes")
		and data.has("days") and data.has("hive"),
		"diagnostics include the state, residents, shops, offices, elevator, day hashes, day log and hive")
	var shown := text.text
	_check(shown.contains("Day 1") and shown.contains(String(data["state_hash"])),
		"the overlay shows the current day and state hash")
	_check(shown.contains("Residents (") and shown.contains("Shops ("),
		"the overlay lists residents and shops")
	_check(shown.contains("Rule firings and events") and shown.contains("day_started"),
		"the overlay shows rule firings and the event log")
	_check(shown.contains("Hive hidden weights") and shown.contains("Hive output weights")
		and shown.contains("Hive shop weights") and shown.contains("Hive job weights"),
		"the overlay shows the hive weights")
	_check(data.has("coins") and data.has("edited"), "diagnostics include coins and the edited tag")
	_check((data["day_hashes"] as Array).size() == 1, "each resolved day keeps its state hash")
	_press_action(overlay, &"toggle_debug")
	_check(not panel.visible, "the debug toggle closes the diagnostics panel")

	var bare: Node = (load("res://scripts/bridge/SimCore.cs") as Script).new()
	root.add_child(bare)
	bare.NewGame(1)
	bare.EndDay()
	bare.EndDay()
	var history: Dictionary = bare.Diagnostics()
	_check((history["day_hashes"] as Array).size() == 2 and (history["days"] as Array).size() == 2,
		"day hashes and reports accumulate across days")
	bare.NewGame(2)
	_check((bare.Diagnostics()["day_hashes"] as Array).is_empty(), "a new game clears the day history")
	root.remove_child(bare)
	bare.free()


## The overlay edits the live game through the same typed patches as the CLI: coins, elevator, stock and demand
## change, the save keeps its backup, and the result is tagged edited. Satisfaction says when there is no resident.
func _check_debug_editing(main: Node, core: Node) -> void:
	var overlay := main.find_child("debug_overlay", true, false) as Control
	var coins := main.find_child("debug_edit_coins_button", true, false) as Button
	var satisfaction := main.find_child("debug_edit_satisfaction_button", true, false) as Button
	var stock := main.find_child("debug_edit_stock_button", true, false) as Button
	var demand := main.find_child("debug_edit_demand_button", true, false) as Button
	var elevator := main.find_child("debug_edit_elevator_button", true, false) as Button
	var status := main.find_child("debug_edit_status_label", true, false) as Label
	_check(overlay != null and coins != null and satisfaction != null and stock != null and demand != null
		and elevator != null and status != null, "the overlay exposes the save-edit buttons and status")
	if overlay == null or coins == null or satisfaction == null or stock == null or demand == null \
			or elevator == null or status == null:
		return
	for button in [coins, satisfaction, stock, demand, elevator]:
		_check(button.focus_mode == Control.FOCUS_ALL, "%s is reachable with a controller" % button.name)

	var cafe: Dictionary = core.PlaceFloor("cafe")
	_press_action(overlay, &"toggle_debug")
	_check(coins.has_focus(), "opening the panel focuses its first edit action")

	var before_coins := int(core.Snapshot()["coins"])
	coins.pressed.emit()
	_check(int(core.Snapshot()["coins"]) == before_coins + 100, "Coins +100 edits the live game")
	_check(bool(core.Diagnostics()["edited"]), "an edited state carries the edited tag")
	var save_path := "user://debug_edited_save.json"
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	_check(typeof(saved) == TYPE_DICTIONARY and bool(saved.get("edited", false)),
		"the edited save file is tagged edited")

	var before_speed := int(core.Snapshot()["elevator_speed"])
	elevator.pressed.emit()
	_check(int(core.Snapshot()["elevator_speed"]) == mini(before_speed + 1, 10),
		"Elevator +1 edits the live game")
	_check(FileAccess.file_exists(save_path + ".bak"), "a second edit keeps the previous save as a backup")

	if bool(cafe.get("accepted", false)):
		var before_stock := int((core.Diagnostics()["shops"] as Array)[0]["stock"])
		stock.pressed.emit()
		_check(int((core.Diagnostics()["shops"] as Array)[0]["stock"]) == before_stock + 10,
			"Stock +10 edits the first shop")
		var before_demand := int((core.Diagnostics()["shops"] as Array)[0]["demand"])
		demand.pressed.emit()
		_check(int((core.Diagnostics()["shops"] as Array)[0]["demand"]) == before_demand + 10,
			"Demand +10 edits the first shop")

	var residents: Array = core.Diagnostics()["residents"]
	var before_satisfaction := 0
	if not residents.is_empty():
		before_satisfaction = int(residents[0]["satisfaction"])
	satisfaction.pressed.emit()
	if residents.is_empty():
		_check(status.text.contains("No residents"), "Satisfaction says when there is no resident to edit")
	else:
		_check(int((core.Diagnostics()["residents"] as Array)[0]["satisfaction"])
			== mini(before_satisfaction + 10, 100), "Satisfaction +10 edits the first resident")

	_press_action(overlay, &"toggle_debug")
	_check(not (main.find_child("debug_overlay_panel", true, false) as Control).visible,
		"the debug toggle closes the edit panel")
	_remove_saves(save_path)
	# Each edit rebuilds the floor panels; let their queued frees run before the test exits.
	await process_frame
	await process_frame


## The Credits and support screen opens from the main menu, every support link is focusable, and cancel closes it
## without closing the menu behind it. Each link is a normal action, so the d-pad reaches it and A opens it.
func _check_credits(main: Node) -> void:
	var main_menu := main.find_child("main_menu_layer", true, false) as Control
	var main_credits := main.find_child("main_menu_credits_button", true, false) as Button
	var credits := main.find_child("credits_layer", true, false) as Control
	var close := main.find_child("credits_close_button", true, false) as Button
	var support_page := main.find_child("credits_link_support_page_button", true, false) as Button
	var github := main.find_child("credits_link_github_button", true, false) as Button
	var liberapay := main.find_child("credits_link_liberapay_button", true, false) as Button
	var kofi := main.find_child("credits_link_kofi_button", true, false) as Button
	var version_label := main.find_child("credits_version_label", true, false) as Label
	var engine_label := main.find_child("credits_engine_label", true, false) as Label
	_check(main_menu != null and main_credits != null and credits != null and close != null
		and support_page != null and github != null and liberapay != null and kofi != null
		and version_label != null and engine_label != null,
		"the main menu exposes the credits screen and its support links")
	if main_menu == null or main_credits == null or credits == null or close == null \
			or support_page == null or github == null or liberapay == null or kofi == null \
			or version_label == null or engine_label == null:
		return

	_check(CreditsLayer.SUPPORT_LINKS.size() == 4, "the credits screen names four support links")
	for link in CreditsLayer.SUPPORT_LINKS:
		_check(String(link["url"]).begins_with("https://") and String(link["label"]) != "",
			"support link %s has a label and an https address" % link["id"])
	var links: Array[Button] = [support_page, github, liberapay, kofi]
	for link_button in links:
		_check(link_button.focus_mode == Control.FOCUS_ALL,
			"%s is reachable with a controller" % link_button.name)

	var configured := String(ProjectSettings.get_setting("application/config/version", ""))
	_check(configured != "", "project.godot sets the game version")
	_check(version_label.text.contains("Version %s" % configured) and version_label.text.contains("build"),
		"the credits screen shows the game version and its build type")
	var info := Engine.get_version_info()
	_check(engine_label.text.contains("Godot %d.%d.%d" % [info["major"], info["minor"], info["patch"]])
		and engine_label.text.contains(OS.get_name()),
		"the credits screen shows the engine and platform")

	main_credits.pressed.emit()
	var panel := main_menu.find_child("menu_panel", true, false) as Control
	_check(credits.visible and support_page.has_focus(),
		"Credits opens the credits screen on its first support link")
	_check(panel != null and not panel.visible, "the menu panel steps aside for the credits screen")
	await _check_focus_neighbours(main)

	_press_action(main, &"ui_cancel")
	_check(not credits.visible and main_menu.visible and main_credits.has_focus(),
		"cancel closes the credits screen and returns focus to its menu action")
	_check(panel != null and panel.visible, "the menu panel returns behind the credits screen")


## The support card never shows headless, so it is built directly here. A controller player has to be able to
## reach both buttons, dismiss it with cancel, and get focus back where it was.
func _check_support_notice(main: Node) -> void:
	_remove_saves(TEST_SUPPORT)
	var opener := main.get_viewport().gui_get_focus_owner()
	_check(opener != null, "something has focus before the support card shows")
	var card := await _show_support_card()
	var buttons := card.find_children("*", "Button", true, false)
	var never := buttons[0] as Button
	var dismiss := buttons[1] as Button
	_check(dismiss.has_focus(), "the support card focuses Dismiss")
	var panel := card.find_child("SupportCard", true, false) as Control
	await process_frame
	_check(Rect2(Vector2.ZERO, main.get_viewport().get_visible_rect().size).encloses(panel.get_global_rect()),
		"the support card is wholly on screen")
	if dismiss.has_focus():
		_press_ui(&"ui_left")
		_check(never.has_focus(), "left reaches Don't show again")
		_press_ui(&"ui_up")
		_check(never.has_focus(), "focus stays inside the support card")
		_press_ui(&"ui_cancel")
		_check(not dismiss.is_visible_in_tree() and opener.has_focus(), "cancel dismisses the card and returns focus")
		var label := card.find_children("*", "Label", true, false)[0] as Label
		UiText.set_percent(150)
		_check(label.get_theme_font_size("font_size") == UiText.font(UiText.DEFAULT_FONT_SIZE),
			"the support card follows the text size")
		UiText.set_percent(100)
	card.free()

	card = await _show_support_card()
	(card.find_children("*", "Button", true, false)[0] as Button).grab_focus()
	_press_ui(&"ui_accept")
	var config := ConfigFile.new()
	_check(config.load(TEST_SUPPORT) == OK and bool(config.get_value("support", "opt_out", false)),
		"Don't show again saves the opt-out")
	_check(opener.has_focus(), "opting out returns focus")
	card.free()

	card = await _show_support_card()
	opener.grab_focus()
	_check(not (card.find_children("*", "Button", true, false)[0] as Button).is_visible_in_tree(),
		"the card closes when focus moves elsewhere")
	card.free()
	_remove_saves(TEST_SUPPORT)


func _show_support_card() -> Node:
	var card: Node = (load("res://scripts/ui/support_notice.gd") as GDScript).new()
	card.set("state_path", TEST_SUPPORT)
	root.add_child(card)
	card.call("_build")
	await process_frame
	return card


func _press_ui(action: StringName) -> void:
	for pressed in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		root.push_input(event)


func _has_joypad_event(action: StringName) -> bool:
	if not InputMap.has_action(action):
		return false
	for ev in InputMap.action_get_events(action):
		if ev is InputEventJoypadButton or ev is InputEventJoypadMotion:
			return true
	return false


func _has_keyboard_event(action: StringName) -> bool:
	if not InputMap.has_action(action):
		return false
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			return true
	return false


func _focus_is_null(main: Node) -> bool:
	return main.get_viewport().gui_get_focus_owner() == null


## A kind the view does not know must render with its name shown, and must not crash the view.
func _check_floor_kinds(main: Node) -> void:
	var odd := FloorPanel.build({"id": 9, "kind": "observatory", "capacity": 2, "occupants": 1},
		[{"id": 4, "home_floor_id": 9, "satisfaction": 55}])
	_check(_label_texts(odd) == ["9"], "an unknown floor kind shows only its floor number, with no text on the room")
	odd.free()
	var bare := FloorPanel.build({}, [{}])
	_check(bare != null, "a floor with no fields builds a panel")
	bare.free()

	var snapshot := {
		"day": 3, "coins": 10, "elevator_speed": 3, "residents": [],
		"floors": [{"id": 1, "kind": "observatory", "capacity": 2, "occupants": 0}],
	}
	main.call("_refresh", snapshot)
	_check(_label_texts(main).has("1") and not _label_texts(main).any(func(t: String) -> bool: return t.contains("observatory")),
		"the view renders an unknown floor kind without crashing, and names it nowhere")


## Every focusable control must point at a focusable control in each direction that has one, and at itself where none
## lies. Geometry comes from the laid-out rects, so this waits for layout to settle first.
func _check_focus_neighbours(main: Node) -> void:
	await process_frame
	await process_frame
	var controls := _focusable_controls(main)
	_check(controls.size() >= 3, "main view has at least three focusable controls")
	for c in controls:
		for side in ["left", "right", "top", "bottom"]:
			var target := c.get_node_or_null(c.get("focus_neighbor_" + side)) as Control
			if _has_control_towards(c, controls, side):
				_check(target != null and target != c and controls.has(target) and _points_towards(c, target, side),
					"%s has a focusable neighbour to its %s" % [c.name, side])
			else:
				_check(target == c, "%s has no control to its %s, so that neighbour is itself" % [c.name, side])


func _focusable_controls(node: Node) -> Array[Control]:
	var found: Array[Control] = []
	for child in node.get_children():
		if child is Control and child.focus_mode != Control.FOCUS_NONE and child.is_visible_in_tree():
			found.append(child as Control)
		found.append_array(_focusable_controls(child))
	return found


func _has_control_towards(c: Control, controls: Array[Control], side: String) -> bool:
	var a := c.get_global_rect()
	for other in controls:
		if other == c:
			continue
		var b := other.get_global_rect()
		var shares_row := b.position.y < a.end.y and b.end.y > a.position.y
		var shares_column := b.position.x < a.end.x and b.end.x > a.position.x
		if side == "left" and shares_row and b.get_center().x < a.get_center().x:
			return true
		if side == "right" and shares_row and b.get_center().x > a.get_center().x:
			return true
		if side == "top" and shares_column and b.get_center().y < a.get_center().y:
			return true
		if side == "bottom" and shares_column and b.get_center().y > a.get_center().y:
			return true
	return false


func _points_towards(from: Control, to: Control, side: String) -> bool:
	var d := to.get_global_rect().get_center() - from.get_global_rect().get_center()
	match side:
		"left":
			return d.x < 0
		"right":
			return d.x > 0
		"top":
			return d.y < 0
		_:
			return d.y > 0


## Focus stays on the same button when the view rebuilds, and a rebuild never leaves focus empty.
func _check_focus_restore(main: Node, core: Node) -> void:
	var upgrade := main.find_child("upgrade_elevator_button", true, false) as Control
	upgrade.grab_focus()
	main.call("_refresh", core.Snapshot())
	_check(main.get_viewport().gui_get_focus_owner() == upgrade, "focus stays on its button after a rebuild")
	core.EndDay()
	_check(main.get_viewport().gui_get_focus_owner() != null, "focus is not empty after a day resolves")


## The hold-to-confirm control fires only after its hold time, once per hold, and releasing early cancels.
func _check_hold_to_confirm() -> void:
	var hold := HoldToConfirm.new()
	root.add_child(hold)
	var fired: Array = []
	hold.confirmed.connect(func() -> void: fired.append(true))
	var ms := hold.hold_ms
	_check(ms > 0 and ms == InputDefaults.hold_to_confirm_ms(), "hold time comes from the bindings file")

	# Driven through tick: one millisecond short does nothing, the full time fires exactly once.
	hold.begin_hold()
	hold.tick(ms - 1)
	_check(fired.is_empty(), "does not fire one millisecond before its hold time")
	hold.tick(1)
	_check(fired.size() == 1, "fires once its hold time is reached")
	hold.tick(ms)
	_check(fired.size() == 1, "does not fire again while still held")
	hold.end_hold()

	# Progress shows as text: half way reads 50%.
	hold.begin_hold()
	hold.tick(ms / 2)
	_check(hold.text.contains("50%"), "progress is shown as text")
	hold.end_hold()

	# Through the real input path, on the focused control.
	hold.grab_focus()
	Input.action_press(&"ui_accept")
	hold._process(float(ms - 100) / 1000.0)
	_check(fired.size() == 1, "a real hold does not fire early")
	hold._process(0.2)
	_check(fired.size() == 2, "a real hold fires after its hold time")
	hold._process(0.5)
	_check(fired.size() == 2, "a real hold fires once, not again while held")
	Input.action_release(&"ui_accept")
	hold._process(0.016)

	Input.action_press(&"ui_accept")
	hold._process(float(ms) / 2000.0)
	Input.action_release(&"ui_accept")
	hold._process(0.016)
	Input.action_press(&"ui_accept")
	hold._process(float(ms - 1) / 1000.0)
	Input.action_release(&"ui_accept")
	hold._process(0.016)
	_check(fired.size() == 2, "releasing early cancels the hold, so a fresh hold starts from zero")

	# Not focused: the hold action does nothing.
	hold.release_focus()
	Input.action_press(&"ui_accept")
	hold._process(float(ms) / 500.0)
	Input.action_release(&"ui_accept")
	_check(fired.size() == 2, "an unfocused hold control ignores the hold action")

	root.remove_child(hold)
	hold.free()


func _label_texts(node: Node) -> Array[String]:
	var texts: Array[String] = []
	if node is Label:
		texts.append(node.text)
	for child in node.get_children():
		texts.append_array(_label_texts(child))
	return texts


## Measured on a bare SimCore with no view and no signal listeners, so only the boundary is timed.
func _measure_crossing() -> void:
	var bare: Node = (load("res://scripts/bridge/SimCore.cs") as Script).new()
	root.add_child(bare)
	bare.NewGame(1)
	bare.PlaceFloor("home")

	var t0 := Time.get_ticks_usec()
	for i in SNAPSHOT_CALLS:
		bare.Snapshot()
	var snap_us := float(Time.get_ticks_usec() - t0) / SNAPSHOT_CALLS

	t0 = Time.get_ticks_usec()
	for i in END_DAY_CALLS:
		bare.EndDay()
	var day_us := float(Time.get_ticks_usec() - t0) / END_DAY_CALLS

	print("[smoke] crossing cost, 1 floor, <=2 residents, bare node: Snapshot %.1f us/call, EndDay (sim day + payload + emit) %.1f us/call" % [snap_us, day_us])
	bare.queue_free()


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


## The hive-wide staffing command crosses the bridge without a floor argument.
func _check_staffing_boundary() -> void:
	var core: Node = (load("res://scripts/bridge/SimCore.cs") as Script).new()
	root.add_child(core)
	core.NewGame(1)
	var result: Dictionary = core.StaffOffice()
	_check(ReasonText.message("Staff office", {"accepted": false, "reason": "no_open_jobs"}) == "Staff office: No office has an open job.",
		"a rejected office hire says why in a sentence, not a code")
	_check(ReasonText.message("Build home", {"accepted": true, "reason": "ok"}) == "Build home: done.", "an accepted command says it is done")
	_check(ReasonText.message("Build home", {"accepted": false, "reason": "made_up_code"}) == "Build home: That can't be done right now.",
		"an unlisted code still reads as a rejection")
	_check(result.get("accepted") == false and String(result.get("reason")) == "no_open_jobs",
		"the boundary exposes hive-wide staffing")
	root.remove_child(core)
	core.free()


## The index names the clips the view needs, frame timing follows the clip's loop mode, and a player stacks one layer
## per strip and cuts the variation cell the index describes.
func _check_animation_clips() -> void:
	var idle := SpriteSheet.clip("citizen.idle")
	_check(not idle.is_empty() and int(idle["frames"]) == 2, "citizen.idle is in the index with 2 frames")
	_check(SpriteSheet.clip("no.such_clip").is_empty(), "an unknown clip id gives an empty entry, not an error")
	_check(SpriteSheet.frame_at(0.0, 4, 10, "loop") == 0 and SpriteSheet.frame_at(0.45, 4, 10, "loop") == 0 \
		and SpriteSheet.frame_at(0.35, 4, 10, "loop") == 3, "a loop clip wraps back to frame 0")
	_check(SpriteSheet.frame_at(99.0, 3, 8, "once") == 2, "a once clip holds its last frame")
	var ping := [0, 1, 2, 1, 0]
	for step in ping.size():
		_check(SpriteSheet.frame_at(float(step), 3, 1, "ping_pong") == ping[step],
			"ping_pong step %d shows frame %d" % [step, ping[step]])

	var player := ClipPlayer.new()
	player.setup("citizen.idle", 3)
	_check(player.layer_count() == idle["strips"].size(), "the player has one layer per strip")
	_check(player.current_frame() == 0, "the player starts on frame 0")
	var cell := SpriteSheet.cell(idle, idle["strips"][0], 3, 1) as AtlasTexture
	_check(cell != null and cell.region.size == Vector2(16, 24), "a cell is one frame in size")
	_check(cell != null and cell.region.position == Vector2(16, 3 * 24),
		"a cell is cut at its frame column and variation row")
	player.free()


## The lobby car runs its close, trips and open sequence, and a new day interrupts a run still going. The park's
## fountain and the commuting walk come from the snapshot, and the park can be built from the view.
func _check_lobby_and_park(main: Node) -> void:
	var lobby := LobbyPanel.new()
	lobby.set_speed(3)
	lobby.run_day(2)
	_check(lobby.is_busy(), "a day with trips starts the lobby car")
	var seen_closed := false
	for i in 400:
		lobby.tick(0.01)
		seen_closed = seen_closed or lobby.car_frame() == 0
	_check(not lobby.is_busy(), "the lobby car finishes its sequence")
	_check(lobby.car_frame() == 2, "the car ends with its doors open")
	_check(seen_closed, "the car begins with its doors closed")

	lobby.run_day(5)
	lobby.tick(0.1)
	lobby.run_day(1)
	for i in 400:
		lobby.tick(0.01)
	_check(not lobby.is_busy() and lobby.car_frame() == 2, "a new day replaces a run still going and ends open")

	lobby.run_day(0)
	_check(not lobby.is_busy(), "a day without trips leaves the car idle")
	lobby.free()

	var car := ClipPlayer.new()
	car.setup("lobby.car_moving", 0, 3)
	car.advance(1.49)
	_check(car.is_running(), "three cycles of car_moving (1.5 s) keep it running before the end")
	car.advance(0.02)
	_check(not car.is_running() and car.current_frame() == 1, "three cycles end on the last frame of the clip")
	car.free()

	var park := FloorPanel.build({"id": 3, "kind": "park", "capacity": 0, "occupants": 0}, [])
	var fountains := _players_in(park).filter(func(p: ClipPlayer) -> bool: return p.clip_id() == "amenity.fountain_water")
	_check(fountains.size() == FloorRoom.FOUNTAIN_REPEATS, "a park plays its fountain over each tile repeat")
	_check(not fountains.is_empty() and is_equal_approx(fountains[0].position.x, FloorRoom.FOUNTAIN_X * FloorRoom.ROOM_SCALE) and is_equal_approx(fountains[0].position.y, 0.0), "the fountain sits where the spread's fixture is")
	if not fountains.is_empty():
		fountains[0].advance(1.0)
		_check(fountains[0].current_frame() != 0, "the fountain's water moves: its clip advances to a later frame")
	park.free()

	var panel := FloorPanel.build({"id": 1, "kind": "home", "capacity": 2, "occupants": 2},
		[{"id": 7, "home_floor_id": 1, "satisfaction": 60, "job_floor_id": 2},
		 {"id": 8, "home_floor_id": 1, "satisfaction": 60, "job_floor_id": -1}])
	var clips := _players_in(panel).map(func(p: ClipPlayer) -> String: return p.clip_id())
	_check(clips.has("citizen.walk") and clips.has("citizen.idle"),
		"a resident with a job walks and one without stands idle")
	_check(_label_texts(panel) == ["1"], "a home floor shows residents, not text about them")
	panel.free()

	var shop_panel := FloorPanel.build({"id": 5, "kind": "cafe", "capacity": 0, "occupants": 0, "stock": 30, "demand": 40, "jobs": 0, "filled": 0}, [])
	var short := shop_panel.find_child("shelves_short", true, false) as ColorRect
	_check(short != null and is_equal_approx(short.color.a, FloorRoom.SHELF_DIM * 0.25),
		"a shop's shelves dim in proportion to its stock shortfall")
	_check(_label_texts(shop_panel) == ["5"], "a shop shows its stock as shelves, not as text")
	shop_panel.free()
	var stocked := FloorPanel.build({"id": 5, "kind": "cafe", "capacity": 0, "occupants": 0, "stock": 40, "demand": 40}, [])
	var full := stocked.find_child("shelves_short", true, false) as ColorRect
	_check(full != null and full.color.a == 0.0, "fully stocked shelves are not dimmed")
	stocked.free()
	var office_panel := FloorPanel.build({"id": 6, "kind": "office", "capacity": 0, "occupants": 0, "stock": 0, "demand": 0, "jobs": 2, "filled": 1}, [])
	_check(_players_in(office_panel).size() == 1, "an office shows one member of staff at each filled desk")
	_check(_label_texts(office_panel) == ["6"], "an office shows its staffing as people at desks, not as text")
	office_panel.free()

	_check(SpriteSheet.static_slot("lobby", "background") != null, "the lobby background comes from the atlas")
	_check(SpriteSheet.static_cell("lobby", "lobby.background-00-0") != null, "a static variation is found by id")

	var build_park := main.find_child("place_park_button", true, false) as Button
	_check(build_park != null and build_park.focus_mode != Control.FOCUS_NONE, "the view has a focusable park button")
	var build_office := main.find_child("place_office_button", true, false) as Button
	var build_cafe := main.find_child("place_cafe_button", true, false) as Button
	var restock := main.find_child("restock_shop_button", true, false) as Button
	var staff := main.find_child("staff_office_button", true, false) as Button
	_check(build_office != null and build_office.focus_mode != Control.FOCUS_NONE, "the view has a focusable office button")
	_check(build_cafe != null and build_cafe.focus_mode != Control.FOCUS_NONE, "the view has a focusable cafe button")
	_check(restock != null and restock.focus_mode != Control.FOCUS_NONE, "the view has a focusable restock button")
	_check(staff != null and staff.focus_mode != Control.FOCUS_NONE, "the view has a focusable staff button")
	var prev_kind := main.find_child("prev_build_kind_button", true, false) as Button
	var build_selected := main.find_child("build_selected_button", true, false) as Button
	var next_kind := main.find_child("next_build_kind_button", true, false) as Button
	_check(prev_kind != null and prev_kind.focus_mode != Control.FOCUS_NONE, "the view has a focusable previous-kind button")
	_check(build_selected != null and build_selected.focus_mode != Control.FOCUS_NONE, "the view has a focusable build-selected button")
	_check(next_kind != null and next_kind.focus_mode != Control.FOCUS_NONE, "the view has a focusable next-kind button")


## The shaft car starts at the lobby, visits the floor stops, opens at each, and returns to the lobby. A new day
## replaces a visit still going, and a day without floors leaves the car idle.
func _check_elevator_visits() -> void:
	var shaft := TowerShaft.new()
	shaft.size = Vector2(60, 603)
	var dings: Array = []
	shaft.floor_opened.connect(func() -> void: dings.append(true))
	var lobby_y := 603.0 - 144.0
	shaft.run_day(2, [0.0, 144.0])
	_check(shaft.is_busy(), "a day with trips starts the shaft car")
	_check(absf(shaft.car_y() - lobby_y) < 0.5, "the shaft car starts at lobby level")

	var reached_top := false
	var reached_next := false
	for i in 600:
		shaft.tick(0.01)
		if absf(shaft.car_y()) < 0.5:
			reached_top = true
		if absf(shaft.car_y() - 144.0) < 0.5:
			reached_next = true
	_check(reached_top, "the shaft car visits the top floor")
	_check(reached_next, "the shaft car visits the next floor")
	_check(not shaft.is_busy(), "the shaft car finishes its visits")
	_check(absf(shaft.car_y() - lobby_y) < 0.5, "the shaft car returns to the lobby")
	_check(shaft.car_frame() == 2, "the shaft car ends with its doors open")
	_check(dings.size() == 2, "the shaft dings at each floor open, not at the lobby")

	shaft.run_day(3, [0.0, 144.0])
	shaft.tick(0.4)
	shaft.run_day(1, [144.0])
	for i in 300:
		shaft.tick(0.01)
	_check(not shaft.is_busy() and absf(shaft.car_y() - lobby_y) < 0.5,
		"a new day replaces a visit still going and ends at the lobby")
	_check(dings.size() == 3, "a replaced day dings only for its own floor opens")

	shaft.run_day(0, [])
	_check(not shaft.is_busy(), "a day without trips leaves the shaft car idle")
	_check(absf(shaft.car_y() - lobby_y) < 0.5, "a day without trips leaves the car at the lobby")
	_check(dings.size() == 3, "a day without trips does not ding")
	shaft.free()


## The car keeps its height when a new day, an empty day or a resize arrives mid-trip, so it never jumps: each tick
## moves it a short way, and it still ends at the lobby with its doors open.
func _check_elevator_no_jump() -> void:
	for scenario in ["new_day", "empty_day", "resize"]:
		var shaft := TowerShaft.new()
		shaft.size = Vector2(60, 603)
		shaft.run_day(2, [0.0, 144.0])
		var guard := 0
		while shaft.car_y() > 603.0 - 144.0 - 200.0 and guard < 10000:
			shaft.tick(0.01)
			guard += 1
		var mid_trip := shaft.car_y()
		var largest := 0.0
		var previous := mid_trip
		match scenario:
			"new_day":
				shaft.run_day(1, [144.0])
			"empty_day":
				shaft.run_day(0, [])
			"resize":
				shaft.size = Vector2(60, 747)
		largest = absf(shaft.car_y() - previous)
		previous = shaft.car_y()
		guard = 0
		while shaft.is_busy() and guard < 100000:
			shaft.tick(0.01)
			largest = maxf(largest, absf(shaft.car_y() - previous))
			previous = shaft.car_y()
			guard += 1
		var lobby_y := shaft.size.y - 144.0
		_check(mid_trip < lobby_y - 200.0 and largest < 20.0,
			"the shaft car does not jump on %s mid-trip (largest step %.1f px)" % [scenario, largest])
		_check(absf(shaft.car_y() - lobby_y) < 0.5 and shaft.car_frame() == 2,
			"the shaft car ends at the lobby with its doors open after %s" % scenario)
		shaft.free()


## A tall shaft's longest trip, from the top floor to the lobby, moves the car at a steady pace. The travel time must grow
## with the distance, so no tick moves the car more than a fraction of a tall shaft.
func _check_tall_shaft_travel() -> void:
	var shaft := TowerShaft.new()
	shaft.size = Vector2(60, 167 * 144)
	var lobby_y := shaft.size.y - 144.0
	shaft.run_day(1, [0.0])
	var largest := 0.0
	var previous := shaft.car_y()
	var guard := 0
	while shaft.is_busy() and guard < 100000:
		shaft.tick(0.01)
		largest = maxf(largest, absf(shaft.car_y() - previous))
		previous = shaft.car_y()
		guard += 1
	_check(largest < 50.0, "a 167-floor trip never moves the car more than 50 px a tick (largest %.1f px)" % largest)
	_check(absf(shaft.car_y() - lobby_y) < 0.5 and shaft.car_frame() == 2,
		"a 167-floor trip ends at the lobby with its doors open")
	shaft.free()


## An upgraded elevator reaches the same floor in fewer ticks. The door phase is identical, so the difference is
## the travel time from the lobby to the top floor.
func _check_elevator_speed() -> void:
	var shaft := TowerShaft.new()
	shaft.size = Vector2(60, 603)
	shaft.set_speed(3)
	var slow := _ticks_to_top(shaft)
	shaft.set_speed(10)
	var fast := _ticks_to_top(shaft)
	_check(slow > 0 and fast > 0 and fast < slow,
		"a faster elevator reaches the top floor sooner (speed 3: %d ticks, speed 10: %d ticks)" % [slow, fast])
	shaft.free()


func _ticks_to_top(shaft: TowerShaft) -> int:
	shaft.run_day(1, [0.0])
	for i in 1000:
		shaft.tick(0.01)
		if absf(shaft.car_y()) < 0.5:
			return i + 1
	return 0


func _players_in(node: Node) -> Array[ClipPlayer]:
	var found: Array[ClipPlayer] = []
	for child in node.get_children():
		if child is ClipPlayer:
			found.append(child)
		found.append_array(_players_in(child))
	return found


## Save writes to user://, a load restores the same hash, a day changes it, a damaged main save falls back to the
## backup and says so, and a missing save is reported. The files are removed afterwards.
func _check_save_and_load(main: Node) -> void:
	var core: Node = main.get_node("SimCore")
	var path := "user://smoke_save.json"
	_remove_saves(path)
	var hash_before: String = core.Snapshot()["state_hash"]
	var saved: Dictionary = core.SaveGame(path)
	_check(saved["accepted"] == true, "a save writes to user://")

	core.EndDay()
	_check(String(core.Snapshot()["state_hash"]) != hash_before, "a day changes the state hash")
	var loaded: Dictionary = core.LoadGame(path)
	_check(loaded["accepted"] == true and loaded["source"] == "main", "a load reads the main save")
	_check(String(core.Snapshot()["state_hash"]) == hash_before, "a loaded game has the hash it was saved with")

	core.EndDay()
	core.SaveGame(path) # the second save keeps the first as the backup
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("{ truncated")
	file.close()
	loaded = core.LoadGame(path)
	_check(loaded["accepted"] == true and loaded["source"] == "backup", "a damaged save falls back to the backup")
	_check(String(core.LoadGame("user://no_such_save.json")["reason"]) == "missing", "a missing save is reported as missing")
	_remove_saves(path)


## Every sound the index lists loads and plays, a name the index does not list returns false, and the index's
## sound count matches what loaded. The check reads the index itself, so a sound that fails to load is caught.
func _check_sound_effects() -> void:
	var index: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sfx/index.json"))
	_check(typeof(index) == TYPE_DICTIONARY and index.has("sounds"), "the sound index parses")
	var names: Array = []
	if typeof(index) == TYPE_DICTIONARY:
		for entry in index.get("sounds", []):
			names.append(entry["name"])
	_check(not names.is_empty(), "the sound index lists sounds")

	var sfx := SfxPlayer.new()
	root.add_child(sfx)
	_check(sfx.load_index("res://assets/sfx/index.json") == names.size(), "every sound in the index loads")
	for sound_name in names:
		_check(sfx.has_sound(sound_name), "%s is loaded" % sound_name)
		_check(sfx.play(sound_name) == true, "%s plays" % sound_name)
	_check(sfx.play(&"no_such_sound") == false, "an unknown sound name returns false")
	_check(sfx.has_sound(&"no_such_sound") == false, "an unknown sound name is not loaded")

	sfx.set_volume_percent(50)
	_check(sfx.volume_percent() == 50, "sound volume can be set")
	_check(sfx.output_db() < 0.0, "half volume is quieter than unity")
	sfx.set_muted(true)
	_check(sfx.is_muted(), "sound can be muted")
	_check(sfx.output_db() <= -79.0, "mute silences the output")
	_check(sfx.play(&"ui_move") == false, "a muted player does not start a sound")
	sfx.set_muted(false)
	sfx.set_volume_percent(100)
	_check(is_equal_approx(sfx.output_db(), 0.0), "full volume is unity gain")
	_check(sfx.play(&"ui_move") == true, "an unmuted player starts a sound")

	root.remove_child(sfx)
	sfx.free()


## Mute and volume round-trip through a settings file, a missing file keeps the defaults, and setting the same
## value does not signal another save.
func _check_slow_animations() -> void:
	var path := "user://smoke_animation_speed.cfg"
	_remove_saves(path)
	var keep := ConfigFile.new()
	keep.set_value("window", "width", 800)
	keep.save(path)

	var first := AnimationSpeed.new()
	first.load_settings(path)
	_check(not first.is_slow() and first.time_scale() == 1.0, "animations run at normal speed by default")
	var changes: Array = []
	first.changed.connect(func() -> void: changes.append(true))
	first.set_slow(true)
	first.set_slow(true)
	_check(changes.size() == 1, "turning slow animations on signals once")
	_check(first.time_scale() == AnimationSpeed.SLOW_SCALE and AnimationSpeed.SLOW_SCALE < 1.0,
		"slow animations run at the slow scale")

	var second := AnimationSpeed.new()
	second.load_settings(path)
	_check(second.is_slow(), "slow animations survive a relaunch")
	var saved := ConfigFile.new()
	saved.load(path)
	_check(int(saved.get_value("window", "width", 0)) == 800, "saving animation speed keeps the window section")

	var shaft := TowerShaft.new()
	shaft.size = Vector2(60, 603)
	shaft.set_time_scale(AnimationSpeed.SLOW_SCALE)
	var scaled := true
	for player in _players_in(shaft):
		scaled = scaled and is_equal_approx(player.time_scale, AnimationSpeed.SLOW_SCALE)
	_check(scaled, "the elevator car's clips follow the slow scale")
	shaft.free()
	_remove_saves(path)


func _check_hold_to_confirm_option() -> void:
	var path := "user://smoke_ui_options.cfg"
	_remove_saves(path)
	var keep := ConfigFile.new()
	keep.set_value("animation", "slow", true)
	keep.save(path)

	var first := UiOptions.new()
	first.load_settings(path)
	_check(not first.holds_to_confirm(), "hold to confirm is off by default")
	first.set_hold_to_confirm(true)
	var second := UiOptions.new()
	second.load_settings(path)
	_check(second.holds_to_confirm(), "hold to confirm survives a relaunch")
	var saved := ConfigFile.new()
	saved.load(path)
	_check(bool(saved.get_value("animation", "slow", false)), "saving hold to confirm keeps the animation section")

	var slots := SaveSlots.new("user://smoke_ui_options_slot.json")
	var layer := SaveSlotsLayer.new(SfxPlayer.new(), slots, second)
	root.add_child(layer)
	layer._choose_confirm_button()
	_check(layer._hold_confirm.visible and not layer._confirm_button.visible,
		"a destructive prompt uses the held confirm when hold to confirm is on")
	second.set_hold_to_confirm(false)
	layer._choose_confirm_button()
	_check(layer._confirm_button.visible and not layer._hold_confirm.visible,
		"a destructive prompt uses the plain confirm when hold to confirm is off")
	root.remove_child(layer)
	layer.free()
	_remove_saves(path)


## The car reports each floor it stops at, in order. Commuters leave their home floor and arrive at their job floor,
## and a worker arrives only once a day.
func _check_commute() -> void:
	var shaft := TowerShaft.new()
	shaft.size = Vector2(60, 603)
	var reported: Array = []
	shaft.stop_opened.connect(func(id: int) -> void: reported.append(id))
	shaft.run_day(2, [400.0, 200.0], [7, 3])
	var guard := 0
	while shaft.is_busy() and guard < 100000:
		shaft.tick(0.05)
		guard += 1
	_check(reported == [7, 3], "the car reports the floors it stops at, in order (got %s)" % str(reported))
	shaft.free()

	var home := FloorRoom.new({"id": 1, "kind": "home", "capacity": 2, "occupants": 1},
		[{"id": 7, "home_floor_id": 1, "satisfaction": 60, "job_floor_id": 2}])
	var office := FloorRoom.new({"id": 2, "kind": "office", "jobs": 1, "filled": 0}, [])
	var idle_floor := FloorRoom.new({"id": 3, "kind": "unknown"}, [])
	var plan := Commute.stop_plan([office, idle_floor, home],
		[{"id": 7, "home_floor_id": 1, "satisfaction": 60, "job_floor_id": 2}])
	_check(plan["floor_ids"] == [2, 1], "the car stops at the job and home floors of commuters, top floor first (got %s)" % str(plan["floor_ids"]))
	idle_floor.free()
	var commute := Commute.new()
	var rooms := [home, office]
	_check(_players_in(home).size() == 1, "a commuter starts on their home floor")
	commute.stop_opened(rooms, [{"id": 7, "home_floor_id": 1, "job_floor_id": 2}], 1)
	_check(home.commute_out(7) == false, "a commuter who has already left cannot leave again")
	for i in 40:
		home._process(0.1)
	_check(_players_in(home).is_empty(), "a commuter walks off the floor they live on")

	commute.stop_opened(rooms, [{"id": 7, "home_floor_id": 1, "job_floor_id": 2}], 2)
	commute.stop_opened(rooms, [{"id": 7, "home_floor_id": 1, "job_floor_id": 2}], 2)
	var walkers := _players_in(office).filter(func(p: ClipPlayer) -> bool: return p.clip_id() == "citizen.walk")
	_check(walkers.size() == 1, "a worker arrives at their job once a day, however many stops there are")
	for i in 40:
		office._process(0.1)
	var settled := _players_in(office).filter(func(p: ClipPlayer) -> bool: return p.clip_id() == "citizen.idle")
	_check(settled.size() >= 1, "an arriving worker settles at their desk")
	home.free()
	office.free()


## A resident's satisfaction shows in the figure: content residents are full colour at the normal pace, and
## discontent ones are dimmed and idle slowly.
## Every floor has a bottom rule along its room, so each floor reads as its own slab.
func _check_floor_edges() -> void:
	var floor_room := FloorRoom.new({"id": 1, "kind": "home", "capacity": 2, "occupants": 0}, [])
	root.add_child(floor_room)
	var edge := floor_room.find_child("floor_edge", true, false) as ColorRect
	_check(edge != null, "each floor has a bottom edge rule")
	if edge != null:
		_check(edge.size.y == FloorRoom.EDGE_HEIGHT * FloorRoom.ROOM_SCALE and edge.position.y > 0,
			"the edge rule sits along the bottom of the room")
	root.remove_child(floor_room)
	floor_room.free()


func _check_resident_mood() -> void:
	var home := FloorRoom.new({"id": 1, "kind": "home", "capacity": 2, "occupants": 2}, [
		{"id": 4, "home_floor_id": 1, "satisfaction": 0, "job_floor_id": -1},
		{"id": 5, "home_floor_id": 1, "satisfaction": 100, "job_floor_id": -1},
	])
	var idle := _players_in(home).filter(func(p: ClipPlayer) -> bool: return p.clip_id() == "citizen.idle")
	_check(idle.size() == 2, "each resident at home has an idle figure")
	if idle.size() == 2:
		var a: ClipPlayer = idle[0]
		var b: ClipPlayer = idle[1]
		var low: ClipPlayer = a if a.modulate.r < b.modulate.r else b
		var high: ClipPlayer = b if low == a else a
		_check(is_equal_approx(low.time_scale, FloorRoom.MOOD_SLOW), "a resident at 0 satisfaction idles at the slow pace")
		_check(is_equal_approx(high.time_scale, 1.0), "a resident at 100 satisfaction idles at the normal pace")
		_check(is_equal_approx(high.modulate.r, 1.0) and low.modulate.r < 1.0, "a discontent resident is dimmed and a content one is in full colour")
	home.free()


func _check_room_backgrounds() -> void:
	var cases := {"home": true, "office": true, "park": true, "bakery": true, "mystery": false}
	for kind in cases:
		var card := FloorPanel.build({"id": 1, "kind": kind, "is_shop": kind == "bakery"}, [])
		var room := card.find_child("room_background", true, false) as TextureRect
		var shown := room != null and room.texture != null and room.texture.get_width() == 288
		_check(shown == cases[kind], "a %s floor %s a full-width room background" % [kind, "gets" if cases[kind] else "gets no"])
		card.free()


## The status line shows a check for a done command, a warning for a refusal, and no icon for a plain note.
func _check_status_tone() -> void:
	var line := StatusLine.new()
	root.add_child(line)
	line.show_message("Build home: done.", "done")
	_check(line.icon_visible() and line.text() == "Build home: done.", "a done command shows its check")
	line.show_message("Staff office: No office has an open job.", "refused")
	_check(line.icon_visible(), "a refusal shows its warning")
	line.show_message("Day 3 ended.")
	_check(not line.icon_visible(), "a plain note shows no icon")
	root.remove_child(line)
	line.free()


## The top bar shows the coins, the day and the elevator's speed from the snapshot, each beside its icon.
## The budget line names the last day's income, upkeep and net, and says so when upkeep went unpaid.
func _check_budget_readout() -> void:
	var line := BudgetReadout.new()
	root.add_child(line)
	_check(line.text == BudgetReadout.EMPTY, "the budget line starts empty")
	line.show_day({"income": 12, "expenses": 8, "shortfall": 0})
	_check(line.text == "Last day: 12 in, 8 upkeep, net +4", "the budget line shows a surplus (got '%s')" % line.text)
	line.show_day({"income": 5, "expenses": 8, "shortfall": 3})
	_check(line.text == "Last day: 5 in, 8 upkeep, net -3. Upkeep was not fully paid", "the budget line names a shortfall (got '%s')" % line.text)
	root.remove_child(line)
	line.free()


## The demand line names open jobs, unemployed residents and free rooms, in words.
func _check_demand_readout() -> void:
	var line := DemandReadout.new()
	root.add_child(line)
	line.show_snapshot({"open_jobs": 2, "unemployed": 3, "free_rooms": 1, "daily_capacity": 10})
	_check(line.text == "Jobs open: 2      Unemployed: 3      Free rooms: 1      Carries 10 a day", "the demand line names jobs, unemployed, rooms and the shaft's capacity (got '%s')" % line.text)
	root.remove_child(line)
	line.free()


func _check_header_readout() -> void:
	var header := TowerHeader.new()
	root.add_child(header)
	header.show_snapshot({"coins": 70, "day": 3, "elevator_speed": 2})
	_check(header.readout() == ["70", "Day 3", "Speed 2"], "the top bar reads the coins, day and speed (got %s)" % str(header.readout()))
	header.show_snapshot({"coins": 70, "day": 3, "elevator_speed": 2, "upkeep_per_day": 9})
	_check(header.upkeep_text() == "Upkeep 9 a day", "the top bar shows the day's upkeep (got '%s')" % header.upkeep_text())
	root.remove_child(header)
	header.free()


## A priced sidebar action shows its price from the snapshot and dims while the purse cannot cover it. An unpriced
## action shows no chip.
## The kind picker names the kind it will build, and its cycle buttons name the kinds either side of it.
## The rent command reaches the core: a level off the list is rejected, a level on it is accepted, and the tower is
## restored to the level it started at, so the checks after this one see the shipped economy.
func _check_rent_command(core: Node) -> void:
	var start: int = int(core.Snapshot()["rent_level"])
	var bad: Dictionary = core.SetRentLevel(99)
	_check(not bool(bad["accepted"]) and bad["reason"] == "invalid_rent_level", "the core rejects a rent level off the list")
	var good: Dictionary = core.SetRentLevel(0)
	_check(bool(good["accepted"]) and int(core.Snapshot()["rent_level"]) == 0, "the core accepts a rent level on the list")
	core.SetRentLevel(start)
	_check(int(core.Snapshot()["rent_level"]) == start, "the tower is restored to its starting rent level")


## The rent button names the rent it charges and the mood change it brings each day, with a sign on a change.
## The sidebar's levers include the two elevator purchases and the landmark, after the rent button. The landmark names
## its count of the most, so the player sees how many are left.
func _check_elevator_levers() -> void:
	var levers := SidebarLevers.new(null, Callable(), Callable())
	var buttons := levers.make_buttons(func(_text: String, node_name: String, _press: Callable) -> Button:
		var b := Button.new()
		b.name = node_name
		return b
	)
	var names := buttons.map(func(b: Button) -> String: return String(b.name))
	_check(names == ["prev_build_kind_button", "build_selected_button", "next_build_kind_button", "rent_button",
		"elevator_capacity_button", "elevator_car_button", "landmark_button"],
		"the levers include the elevator capacity, car and landmark (got %s)" % str(names))
	levers.show({"max_landmarks": 6, "landmarks": 2})
	_check(buttons[6].text == "Landmark 2 of 6", "the landmark button counts the landmarks built (got '%s')" % buttons[6].text)
	for b in buttons:
		b.free()


func _check_rent_lever() -> void:
	var levers := SidebarLevers.new(null, Callable(), Callable())
	var rent := levers.make_buttons(func(_text: String, node_name: String, _press: Callable) -> Button:
		var b := Button.new()
		b.name = node_name
		return b
	)[3]
	levers.show({"rent_levels": [{"rent": 3, "satisfaction": 3}, {"rent": 5, "satisfaction": 0},
		{"rent": 10, "satisfaction": -6}], "rent_level": 1})
	_check(rent.text == "Rent 5 each, mood 0 a day", "the rent button names its rent and a zero mood change (got '%s')" % rent.text)
	levers.show({"rent_levels": [{"rent": 3, "satisfaction": 3}, {"rent": 5, "satisfaction": 0},
		{"rent": 10, "satisfaction": -6}], "rent_level": 2})
	_check(rent.text == "Rent 10 each, mood -6 a day", "the rent button shows a negative mood change (got '%s')" % rent.text)
	rent.free()


func _check_build_picker() -> void:
	var picker := BuildPicker.new()
	var buttons: Array[Button] = [Button.new(), Button.new(), Button.new()]
	var kinds := BuildKinds.discover()
	_check(kinds.size() >= 2, "the data defines at least two build kinds")
	if kinds.size() < 2:
		return
	picker.apply(buttons)
	_check(buttons[1].text == "Build %s" % kinds[0], "the build button names the first kind")
	_check(buttons[2].text == "%s >" % kinds[1], "the forward button names the next kind")
	_check(buttons[0].text == "< %s" % kinds[kinds.size() - 1], "the back button wraps to the last kind")
	_check(buttons[1].icon != null, "a kind with an icon shows it on the build button")
	picker.move(1)
	picker.apply(buttons)
	_check(buttons[1].text == "Build %s" % kinds[1], "moving the selection changes the build button")
	var priced := Button.new()
	priced.name = "build_selected_button"
	var row := ActionRow.wrap(priced)
	root.add_child(row)
	row.set_price_path(["build", "pharmacy"])
	ActionRow.show_costs({"coins": 0, "costs": {"floors": {"home": 30}, "shops": {"pharmacy": 50}}})
	_check(row.chip().cost() == 50, "the build button prices the selected kind, here a shop")
	row.set_price_path(["build", "home"])
	ActionRow.show_costs({"coins": 0, "costs": {"floors": {"home": 30}, "shops": {"pharmacy": 50}}})
	_check(row.chip().cost() == 30, "the build button prices a floor kind too")
	root.remove_child(row)
	row.free()
	for b in buttons:
		b.free()


func _check_action_costs() -> void:
	var button := Button.new()
	button.name = "place_home_button"
	var row := ActionRow.wrap(button)
	root.add_child(row)
	var costs := {"floors": {"home": 50}, "shops": {}, "elevator_upgrade": 0, "restock": 0}
	ActionRow.show_costs({"coins": 40, "costs": costs})
	var chip := row.chip()
	_check(chip.cost() == 50 and not chip.affordable(), "a home shows its price and is dimmed with too few coins")
	ActionRow.show_costs({"coins": 60, "costs": costs})
	_check(chip.cost() == 50 and chip.affordable(), "a home shows full colour once the purse covers it")
	_check(button.icon != null and button.icon.get_width() == 24, "a home action wears its 12 pixel icon at 2x")
	var pause := Button.new()
	pause.name = "pause_button"
	ActionRow.wrap(pause)
	_check(pause.icon != null and pause.icon.get_width() == 24, "the pause action wears its pixel icon")
	var plain := ActionRow.wrap(Button.new())
	_check(not plain.chip().visible, "an unpriced action shows no chip")
	_check(plain.get_child(0).icon == null, "an action with no icon keeps its text alone")
	root.remove_child(row)
	row.free()
	plain.free()


## At large text sizes the settings panel is taller than the window, so its content scrolls and Close stays reachable.
func _check_settings_scroll() -> void:
	var path := "user://smoke_settings_scroll.cfg"
	_remove_saves(path)
	var layer := SettingsLayer.new(SfxPlayer.new(), WindowState.new(path), InputBindings.new(path), AnimationSpeed.new(), UiOptions.new())
	root.add_child(layer)
	var scroll := layer.find_child("settings_scroll", true, false) as ScrollContainer
	var close := layer.find_child("settings_close_button", true, false) as Button
	_check(scroll != null, "the settings panel's content sits in a scroll container")
	_check(scroll != null and close != null and scroll.is_ancestor_of(close), "Close sits inside the scrolling content")
	root.remove_child(layer)
	layer.free()
	_remove_saves(path)


func _check_text_scale() -> void:
	var path := "user://smoke_text_scale.cfg"
	_remove_saves(path)
	var options := UiOptions.new()
	options.load_settings(path)
	_check(options.text_scale_percent() == 100, "text is at the base size by default")
	var host := Control.new()
	root.add_child(host)
	UiText.bind(host, options)
	var label := Label.new()
	root.add_child(label)
	UiText.track(label, 20)
	_check(label.get_theme_font_size("font_size") == 20, "a tracked label starts at the base size")
	options.set_text_scale_percent(150)
	_check(label.get_theme_font_size("font_size") == 30, "a tracked label resizes when the text size changes")
	_check(UiText.font(16) == 24, "the theme default scales with the text size")
	options.set_text_scale_percent(133)
	_check(options.text_scale_percent() == 150, "a text size outside the steps is ignored")
	_check(options.next_text_scale_percent() == 100, "the text size button wraps back to the base size")
	var reloaded := UiOptions.new()
	reloaded.load_settings(path)
	_check(reloaded.text_scale_percent() == 150, "the text size survives a relaunch")
	root.remove_child(label)
	label.free()
	root.remove_child(host)
	host.free()
	UiText.set_percent(100)
	_remove_saves(path)


func _check_sound_settings() -> void:
	var path := "user://smoke_sound_settings.cfg"
	_remove_saves(path)
	var first := SfxPlayer.new()
	root.add_child(first)
	first.load_settings(path)
	var changes: Array = []
	first.changed.connect(func() -> void: changes.append(true))
	first.set_muted(true)
	first.set_volume_percent(40)
	_check(changes.size() == 2, "changing mute and volume signals a save")
	first.set_volume_percent(40)
	_check(changes.size() == 2, "setting the same volume does not signal a save")
	first.save_settings()
	_check(FileAccess.file_exists(path), "sound settings are written to the settings file")
	root.remove_child(first)
	first.free()

	var second := SfxPlayer.new()
	root.add_child(second)
	second.load_settings(path)
	_check(second.is_muted() and second.volume_percent() == 40,
		"a new sound player loads the saved mute and volume")
	second.reset_to_defaults()
	_check(not second.is_muted() and second.volume_percent() == 100,
		"reset restores the sound defaults")
	root.remove_child(second)
	second.free()
	_remove_saves(path)

	var missing := SfxPlayer.new()
	root.add_child(missing)
	missing.load_settings(path)
	_check(not missing.is_muted() and missing.volume_percent() == 100,
		"a missing settings file keeps the default mute and volume")
	root.remove_child(missing)
	missing.free()


## The Settings button opens a modal panel that groups the sound controls. Mute, volume and close all work, and
## closing with the button or cancel returns focus to Settings.
func _check_settings_panel(main: Node) -> void:
	var players := main.find_children("*", "SfxPlayer", true, false)
	var settings := main.find_child("settings_button", true, false) as Button
	var layer := main.find_child("settings_layer", true, false) as Control
	var close := main.find_child("settings_close_button", true, false) as Button
	var mute := main.find_child("mute_sound_button", true, false) as Button
	var down := main.find_child("volume_down_button", true, false) as Button
	var up := main.find_child("volume_up_button", true, false) as Button
	var reset := main.find_child("settings_reset_button", true, false) as Button
	var fullscreen := main.find_child("fullscreen_toggle", true, false) as Button
	var integer := main.find_child("integer_scaling_toggle", true, false) as Button
	var display_reset := main.find_child("reset_display_button", true, false) as Button
	var label := main.find_child("volume_label", true, false) as Label
	_check(not players.is_empty(), "the view has a sound player")
	_check(settings != null and layer != null and close != null and mute != null and down != null and up != null
		and reset != null and fullscreen != null and integer != null and display_reset != null and label != null,
		"the header and settings panel expose their controls")
	if players.is_empty() or settings == null or layer == null or close == null or mute == null \
			or down == null or up == null or reset == null or fullscreen == null or integer == null \
			or display_reset == null or label == null:
		return

	_check(players[0].is_muted() and players[0].volume_percent() == 40,
		"the view loads saved sound settings")
	_check(label.text == "40%" and mute.text == "Unmute",
		"the sound controls show the loaded settings")
	var saved_label := main.find_child("settings_saved_label", true, false) as Label
	_check(saved_label != null, "settings has a display-save confirmation")

	_check(_has_joypad_event(&"open_settings") and _has_keyboard_event(&"open_settings"),
		"Settings has gamepad and keyboard shortcuts")
	var shortcut := InputDefaults.hint(&"open_settings")
	_check(shortcut.contains("Start") and shortcut.contains("O"), "the Settings shortcut names Start and O")
	_check(settings.text.contains(shortcut), "the Settings button shows its shortcut hint")

	_check(not layer.visible, "settings start closed")
	settings.pressed.emit()
	_check(layer.visible, "the Settings button opens the panel")
	_check(mute.has_focus(), "opening settings focuses its first sound control")
	_check(fullscreen.text.begins_with("Fullscreen: Off") and fullscreen.text.contains("F11 / Back"),
		"the Fullscreen button shows its shortcut")

	var core: Node = main.get_node("SimCore")
	core.NewGame(1)
	var before: Dictionary = core.Snapshot()
	var day_before: int = before["day"]
	var floors_before: int = before["floors"].size()
	var speed_before: int = before["elevator_speed"]
	var coins_before: int = before["coins"]
	_press_action(main, &"end_day")
	_press_action(main, &"place_home")
	_press_action(main, &"upgrade_elevator")
	var blocked: Dictionary = core.Snapshot()
	_check(int(blocked["day"]) == day_before, "End day is blocked while Settings is open")
	_check(blocked["floors"].size() == floors_before and int(blocked["coins"]) == coins_before,
		"building a home is blocked while Settings is open")
	_check(int(blocked["elevator_speed"]) == speed_before and int(blocked["coins"]) == coins_before,
		"upgrading the elevator is blocked while Settings is open")

	var sfx := players[0] as SfxPlayer
	sfx.set_muted(false)
	sfx.set_volume_percent(100)
	mute.pressed.emit()
	_check(sfx.is_muted() and mute.text == "Unmute", "the mute button mutes effects and says so")
	mute.pressed.emit()
	_check(not sfx.is_muted() and mute.text == "Mute", "the mute button unmutes effects")
	down.pressed.emit()
	_check(sfx.volume_percent() == 80 and label.text == "80%", "the volume-down button lowers the level")
	up.pressed.emit()
	_check(sfx.volume_percent() == 100 and label.text == "100%", "the volume-up button raises the level")
	_check(mute.focus_mode != Control.FOCUS_NONE and down.focus_mode != Control.FOCUS_NONE
		and up.focus_mode != Control.FOCUS_NONE and reset.focus_mode != Control.FOCUS_NONE
		and fullscreen.focus_mode != Control.FOCUS_NONE and integer.focus_mode != Control.FOCUS_NONE
		and display_reset.focus_mode != Control.FOCUS_NONE and close.focus_mode != Control.FOCUS_NONE,
		"the settings controls are focusable")
	_check(FileAccess.file_exists(String(main.get("settings_path"))),
		"changing sound settings writes the settings file")

	reset.grab_focus()
	mute.pressed.emit()
	down.pressed.emit()
	reset.pressed.emit()
	_check(not sfx.is_muted() and sfx.volume_percent() == 100 and label.text == "100%"
		and mute.text == "Mute", "Reset restores the default mute and volume")
	_check(reset.has_focus(), "Reset keeps focus on its button")

	_check(display_reset.text == "Reset display", "the Reset display button names its action")
	display_reset.grab_focus()
	display_reset.pressed.emit()
	_check(display_reset.has_focus(), "Reset display keeps focus on its button")
	_check(main.get_window().content_scale_stretch == Window.CONTENT_SCALE_STRETCH_FRACTIONAL
		and main.get_window().min_size == WindowState.MIN_WINDOW_SIZE,
		"Reset display returns to fractional scaling")
	var display_settings := ConfigFile.new()
	display_settings.load(String(main.get("settings_path")))
	_check(not bool(display_settings.get_value("window", "fullscreen", true))
		and not bool(display_settings.get_value("window", "maximized", true))
		and not bool(display_settings.get_value("window", "integer_scaling", true)),
		"Reset display saves windowed fractional mode")
	_check(saved_label != null and saved_label.text == "Saved",
		"saving the display state confirms it")

	close.pressed.emit()
	_check(not layer.visible and settings.has_focus(),
		"Close hides the panel and returns focus to Settings")
	_press_action(main, &"upgrade_elevator")
	var upgraded: Dictionary = core.Snapshot()
	_check(int(upgraded["elevator_speed"]) > speed_before,
		"upgrading the elevator works after Settings closes")
	_press_action(main, &"place_home")
	var built: Dictionary = core.Snapshot()
	_check(built["floors"].size() > floors_before, "building a home works after Settings closes")
	_press_action(main, &"end_day")
	_check(int(core.Snapshot()["day"]) == day_before + 1,
		"End day works again after Settings closes")

	_press_action(main, &"open_settings")
	_check(layer.visible, "the Settings shortcut opens the panel")
	_press_action(main, &"open_settings")
	_check(not layer.visible and settings.has_focus(),
		"the Settings shortcut toggles the panel closed")

	_press_key(main, KEY_O)
	_check(layer.visible, "the O key opens Settings")
	_press_action(main, &"ui_cancel")
	_check(not layer.visible and settings.has_focus(),
		"cancel closes settings and returns focus to Settings")

	_press_joy_button(main, JOY_BUTTON_START)
	_check(layer.visible, "the Start button opens Settings")
	_press_joy_button(main, JOY_BUTTON_START)
	_check(not layer.visible and settings.has_focus(),
		"the Start button toggles Settings closed")

	sfx.set_muted(false)
	sfx.set_volume_percent(100)


## The Controls screen opens from Settings, rebinds a keyboard and gamepad slot, rejects a duplicate, resets,
## and returns focus to Settings.
func _check_remap_panel(main: Node) -> void:
	var settings := main.find_child("settings_button", true, false) as Button
	var settings_layer := main.find_child("settings_layer", true, false) as Control
	var remap_layer := main.find_child("remap_layer", true, false) as Control
	var remap_button := main.find_child("remap_controls_button", true, false) as Button
	var close := main.find_child("controls_close_button", true, false) as Button
	var reset := main.find_child("reset_controls_button", true, false) as Button
	var status := main.find_child("controls_status_label", true, false) as Label
	var panel := main.find_child("remap_panel", true, false)
	_check(settings != null and settings_layer != null and remap_layer != null and remap_button != null
		and close != null and reset != null and status != null and panel != null,
		"the Settings and Controls screens expose their controls")
	if settings == null or settings_layer == null or remap_layer == null or remap_button == null \
			or close == null or reset == null or status == null or panel == null:
		return

	_check(not remap_layer.visible, "the Controls screen starts closed")
	settings.pressed.emit()
	remap_button.pressed.emit()
	_check(not settings_layer.visible and remap_layer.visible,
		"Remap controls replaces Settings with the Controls screen")
	var first := main.find_child("remap_ui_accept_keyboard_0", true, false) as Button
	var end_key := main.find_child("remap_end_day_keyboard_0", true, false) as Button
	var end_pad := main.find_child("remap_end_day_gamepad_0", true, false) as Button
	var debug_chip := main.find_child("remap_toggle_debug_keyboard_0", true, false) as Button
	_check(debug_chip != null and debug_chip.text == "F3",
		"the Controls screen lists the debug toggle in a debug build")
	_check(first != null and end_key != null and end_pad != null and first.has_focus(),
		"the Controls screen lists bindings and focuses the first one")
	if first == null or end_key == null or end_pad == null:
		return

	end_key.pressed.emit()
	_check(end_key.text.begins_with("Press a key"), "pressing a binding asks for the next key")
	panel.call("_input", _pressed_key("Q"))
	_check(end_key.text == "Q" and status.text.contains("Q"),
		"a key rebind updates its button and says so (got '%s', '%s')" % [end_key.text, status.text])
	var end_day := main.find_child("end_day_button", true, false) as Button
	_check(end_day.text.contains("[Q / RB]"), "the header hint follows a rebind")

	end_pad.pressed.emit()
	panel.call("_input", _pressed_gamepad("back"))
	_check(end_pad.text == "RB" and status.text.contains("Toggle fullscreen"),
		"a duplicate gamepad binding is rejected with its owner (got '%s', '%s')" % [end_pad.text, status.text])
	end_pad.pressed.emit()
	panel.call("_input", _pressed_gamepad("x"))
	_check(end_pad.text == "X" and end_day.text.contains("[Q / X]"),
		"a gamepad rebind updates its button and the header hint")

	reset.pressed.emit()
	end_key = main.find_child("remap_end_day_keyboard_0", true, false) as Button
	end_pad = main.find_child("remap_end_day_gamepad_0", true, false) as Button
	_check(end_key != null and end_key.text == "E" and end_pad != null and end_pad.text == "RB"
		and end_day.text.contains("[E / RB]"), "Reset controls restores the defaults")
	close.pressed.emit()
	_check(not remap_layer.visible and settings.has_focus(),
		"Close hides the Controls screen and focuses Settings")


## The window size and maximized state share the settings file with sound. Each writer keeps the other section,
## the view saves its state, and closing maximized keeps the last windowed size.
func _check_window_settings(main: Node) -> void:
	var path := "user://smoke_window_settings.cfg"
	_remove_saves(path)
	WindowState.save_state(path, Vector2i(1100, 700), false, false, false)
	var state := WindowState.load_state(path)
	_check(state["size"] == Vector2i(1100, 700) and not bool(state["maximized"])
		and not bool(state["fullscreen"]) and not bool(state["integer_scaling"]),
		"window size and modes round-trip through settings")

	var sfx := SfxPlayer.new()
	root.add_child(sfx)
	sfx.load_settings(path)
	sfx.set_muted(true)
	sfx.set_volume_percent(40)
	sfx.save_settings()
	state = WindowState.load_state(path)
	_check(state["size"] == Vector2i(1100, 700), "saving sound settings keeps the window size")
	var stored := ConfigFile.new()
	stored.load(path)
	_check(bool(stored.get_value("sound", "muted", false)) and int(stored.get_value("sound", "volume", 0)) == 40,
		"the sound settings share the settings file")
	WindowState.save_state(path, Vector2i(1024, 680), true, false, false)
	stored = ConfigFile.new()
	stored.load(path)
	_check(bool(stored.get_value("sound", "muted", false)) and int(stored.get_value("sound", "volume", 0)) == 40,
		"saving the window state keeps the sound settings")
	WindowState.save_state(path, Vector2i.ZERO, true, false, false)
	state = WindowState.load_state(path)
	_check(state["size"] == Vector2i(1024, 680) and bool(state["maximized"])
		and not bool(state["fullscreen"]) and not bool(state["integer_scaling"]),
		"closing maximized keeps the last windowed size")
	WindowState.save_state(path, Vector2i.ZERO, false, true, false)
	state = WindowState.load_state(path)
	_check(state["size"] == Vector2i(1024, 680) and bool(state["fullscreen"])
		and not bool(state["maximized"]) and not bool(state["integer_scaling"]),
		"fullscreen is separate and keeps the last windowed size")
	WindowState.save_state(path, Vector2i.ZERO, false, false, true)
	state = WindowState.load_state(path)
	_check(state["size"] == Vector2i(1024, 680) and bool(state["integer_scaling"])
		and not bool(state["fullscreen"]) and not bool(state["maximized"]),
		"integer scaling is separate and keeps the last windowed size")
	var keeper := WindowState.new(path)
	root.add_child(keeper)
	_check(root.content_scale_stretch == Window.CONTENT_SCALE_STRETCH_INTEGER
		and root.min_size == root.content_scale_size,
		"saved integer scaling is applied on launch")
	keeper.queue_free()
	WindowState.apply_integer_scaling(root, false)
	root.remove_child(sfx)
	sfx.free()
	_remove_saves(path)
	state = WindowState.load_state(path)
	_check(state["size"] == Vector2i.ZERO and not bool(state["maximized"])
		and not bool(state["fullscreen"]) and not bool(state["integer_scaling"]),
		"a missing settings file has no saved window state")

	var view_keeper := main.find_child("window_state", true, false) as WindowState
	_check(view_keeper != null, "the view has a window-state keeper")
	if view_keeper != null:
		view_keeper.save()
	var view_settings := ConfigFile.new()
	view_settings.load(String(main.get("settings_path")))
	_check(view_settings.has_section_key("window", "width") and view_settings.has_section_key("window", "height")
		and view_settings.has_section_key("window", "maximized")
		and view_settings.has_section_key("window", "fullscreen")
		and view_settings.has_section_key("window", "integer_scaling"),
		"the view saves its window size, modes and scaling")
	_check(view_settings.has_section_key("sound", "volume"),
		"saving the window state keeps the sound settings")


func _pressed_key(name: String) -> InputEventKey:
	var event := InputEventParser.keyboard_event(name) as InputEventKey
	event.pressed = true
	return event


func _pressed_gamepad(name: String) -> InputEvent:
	var event := InputEventParser.gamepad_event(name)
	if event is InputEventJoypadButton:
		(event as InputEventJoypadButton).pressed = true
	elif event is InputEventJoypadMotion:
		(event as InputEventJoypadMotion).axis_value = 1.0
	return event


func _press_action(main: Node, action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	main.call("_unhandled_input", event)


func _press_key(main: Node, keycode: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	event.pressed = true
	main.call("_unhandled_input", event)


func _press_joy_button(main: Node, button: int) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	main.call("_unhandled_input", event)


func _remove_saves(path: String) -> void:
	for suffix in ["", ".bak", ".tmp", ".corrupt"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))


func _remove_slot_saves(base: String) -> void:
	var slots := SaveSlots.new(base)
	for index in range(1, SaveSlots.SLOT_COUNT + 1):
		_remove_saves(slots.path(index))
