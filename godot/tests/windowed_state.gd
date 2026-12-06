extends SceneTree
## Windowed check for WindowState. Each save and load phase runs in separate processes, so each relaunch is real.
##   godot --path godot -s res://tests/windowed_state.gd -- --phase=save
##   godot --path godot -s res://tests/windowed_state.gd -- --phase=load
##   godot --path godot -s res://tests/windowed_state.gd -- --phase=save_fullscreen
##   godot --path godot -s res://tests/windowed_state.gd -- --phase=load_fullscreen
##   godot --path godot -s res://tests/windowed_state.gd -- --phase=panel_fullscreen
##   godot --path godot -s res://tests/windowed_state.gd -- --phase=resize
##   godot --path godot -s res://tests/windowed_state.gd -- --phase=native_fullscreen
##   godot --path godot -s res://tests/windowed_state.gd -- --phase=shortcut
## Needs a display. It is not part of the headless smoke test.

const SETTINGS_PATH := "user://windowed_state_test.cfg"
const PANEL_SETTINGS_PATH := "user://panel_state_test.cfg"
const RESIZE_SETTINGS_PATH := "user://resize_state_test.cfg"
const NATIVE_SETTINGS_PATH := "user://native_state_test.cfg"
const TEST_SIZE := Vector2i(1000, 700)
const OTHER_SIZE := Vector2i(800, 600)
const MAIN_SCENE := "res://scenes/main/main.tscn"

var _failures: Array[String] = []


func _initialize() -> void:
	match _phase():
		"save":
			await _save_phase(false)
		"load":
			await _load_phase(false)
		"save_fullscreen":
			await _save_phase(true)
		"load_fullscreen":
			await _load_phase(true)
		"panel_fullscreen":
			await _panel_phase()
		"resize":
			await _resize_phase()
		"native_fullscreen":
			await _native_fullscreen_phase()
		"shortcut":
			await _shortcut_phase()
		_:
			_fail("expected --phase=save or --phase=load")
	_finish()


func _save_phase(fullscreen: bool) -> void:
	_remove_settings()
	var window := root
	window.mode = Window.MODE_WINDOWED
	window.size = OTHER_SIZE
	await create_timer(0.2).timeout

	var keeper := WindowState.new(SETTINGS_PATH)
	root.add_child(keeper)
	window.size = TEST_SIZE
	await create_timer(0.5).timeout
	window.mode = Window.MODE_FULLSCREEN if fullscreen else Window.MODE_MAXIMIZED
	await create_timer(1.2 if fullscreen else 0.7).timeout
	var mode_name := "fullscreen" if fullscreen else "maximized"
	_check(_mode_ok(fullscreen), "the test window enters %s" % mode_name)

	var connected := window.close_requested.get_connections().any(
		func(connection: Dictionary) -> bool:
			return connection["callable"].get_object() == keeper and connection["callable"].get_method() == "save")
	_check(connected, "WindowState saves when the window close is requested")

	# Emitting close_requested ends the test process, so the hook is checked above and the same save callback
	# is called directly. The phase then exits, closing the window; the load phase is a fresh process.
	keeper.save()
	var state := WindowState.load_state(SETTINGS_PATH)
	_check(state["size"] == TEST_SIZE and bool(state["maximized"]) == not fullscreen
		and bool(state["fullscreen"]) == fullscreen and not bool(state["integer_scaling"]),
		"%s and close save the windowed size and mode (got %s, maximized %s, fullscreen %s)" % [
			mode_name, state["size"], state["maximized"], state["fullscreen"]])
	keeper.queue_free()
	await process_frame


func _load_phase(fullscreen: bool) -> void:
	var window := root
	window.mode = Window.MODE_WINDOWED
	window.size = OTHER_SIZE
	await create_timer(0.2).timeout

	var keeper := WindowState.new(SETTINGS_PATH)
	root.add_child(keeper)
	await create_timer(1.2 if fullscreen else 0.7).timeout
	var mode_name := "fullscreen" if fullscreen else "maximized"
	_check(_mode_ok(fullscreen), "a relaunch restores %s" % mode_name)

	window.mode = Window.MODE_WINDOWED
	await create_timer(0.8).timeout
	_check(_near(window.size, TEST_SIZE),
		"the restored window returns to its last windowed size (got %s)" % window.size)
	keeper.queue_free()
	await process_frame
	_remove_settings()


func _mode_ok(fullscreen: bool) -> bool:
	if fullscreen:
		return root.mode == Window.MODE_FULLSCREEN or root.mode == Window.MODE_EXCLUSIVE_FULLSCREEN
	return root.mode == Window.MODE_MAXIMIZED


## The in-game Settings toggles switch the real window to fullscreen and back and between fractional and
## integer scaling, keeping focus, and Reset display returns to a windowed, fractional-scale window at the base
## size. Size restoration is covered by the save and load phases; the OS can restore this bare test window's
## frame asynchronously.
func _panel_phase() -> void:
	var window := root
	window.mode = Window.MODE_WINDOWED
	await create_timer(0.2).timeout

	_remove_file(PANEL_SETTINGS_PATH)
	var sfx := SfxPlayer.new()
	root.add_child(sfx)
	var opener := Button.new()
	root.add_child(opener)
	var keeper := WindowState.new(PANEL_SETTINGS_PATH)
	root.add_child(keeper)
	var bindings := InputBindings.new(PANEL_SETTINGS_PATH)
	bindings.install()
	var panel := SettingsPanel.new(sfx, keeper, bindings, AnimationSpeed.new(), UiOptions.new())
	root.add_child(panel)
	panel.open(opener)
	await create_timer(0.4).timeout

	var toggle := panel.find_child("fullscreen_toggle", true, false) as Button
	var integer := panel.find_child("integer_scaling_toggle", true, false) as Button
	var saved_label := panel.find_child("settings_saved_label", true, false) as Label
	_check(toggle != null and integer != null and saved_label != null,
		"Settings has fullscreen and integer-scaling toggles and a save confirmation")
	if toggle == null or integer == null or saved_label == null:
		return
	_check(toggle.text.begins_with("Fullscreen: Off") and toggle.text.contains("F11 / Back"),
		"the fullscreen toggle starts off and shows its shortcut")
	toggle.grab_focus()
	toggle.pressed.emit()
	await create_timer(1.2).timeout
	_check(_mode_ok(true), "the Settings toggle enters fullscreen")
	_check(toggle.text.begins_with("Fullscreen: On"), "the Settings toggle shows fullscreen on")
	_check(toggle.has_focus(), "the Settings toggle keeps focus")
	_check(saved_label.text == "Saved", "a display save shows its confirmation")
	var saved := WindowState.load_state(PANEL_SETTINGS_PATH)
	_check(bool(saved["fullscreen"]), "the fullscreen toggle saves without closing")

	toggle.pressed.emit()
	await create_timer(1.2).timeout
	_check(window.mode == Window.MODE_WINDOWED, "the Settings toggle leaves fullscreen")
	_check(toggle.text.begins_with("Fullscreen: Off"), "the Settings toggle shows fullscreen off")
	saved = WindowState.load_state(PANEL_SETTINGS_PATH)
	_check(not bool(saved["fullscreen"]), "leaving fullscreen saves without closing")

	_check(integer.text == "Integer scaling: Off", "integer scaling starts off")
	integer.grab_focus()
	integer.pressed.emit()
	await create_timer(0.2).timeout
	_check(window.content_scale_stretch == Window.CONTENT_SCALE_STRETCH_INTEGER,
		"the Settings toggle turns on integer scaling")
	_check(integer.text == "Integer scaling: On", "the Settings toggle shows integer scaling on")
	_check(integer.has_focus(), "the integer-scaling toggle keeps focus")
	_check(window.min_size == window.content_scale_size,
		"integer scaling prevents the window from clipping below the base size")
	await create_timer(0.6).timeout
	saved = WindowState.load_state(PANEL_SETTINGS_PATH)
	_check(bool(saved["integer_scaling"]), "the integer-scaling toggle saves without closing")

	integer.pressed.emit()
	await create_timer(0.9).timeout
	_check(window.content_scale_stretch == Window.CONTENT_SCALE_STRETCH_FRACTIONAL,
		"the Settings toggle turns off integer scaling")
	_check(integer.text == "Integer scaling: Off", "the Settings toggle shows integer scaling off")
	_check(window.min_size == WindowState.MIN_WINDOW_SIZE,
		"fractional scaling restores the small window minimum")
	saved = WindowState.load_state(PANEL_SETTINGS_PATH)
	_check(not bool(saved["integer_scaling"]), "turning integer scaling off saves without closing")

	var display_reset := panel.find_child("reset_display_button", true, false) as Button
	_check(display_reset != null, "Settings has a Reset display action")
	if display_reset != null:
		integer.pressed.emit()
		await create_timer(0.2).timeout
		toggle.pressed.emit()
		await create_timer(1.2).timeout
		_check(_mode_ok(true) and window.content_scale_stretch == Window.CONTENT_SCALE_STRETCH_INTEGER,
			"the reset starts from fullscreen with integer scaling")
		display_reset.grab_focus()
		display_reset.pressed.emit()
		await create_timer(1.6).timeout
		_check(window.mode == Window.MODE_WINDOWED, "Reset display leaves fullscreen")
		_check(window.content_scale_stretch == Window.CONTENT_SCALE_STRETCH_FRACTIONAL,
			"Reset display returns to fractional scaling")
		_check(window.min_size == WindowState.MIN_WINDOW_SIZE,
			"Reset display restores the small window minimum")
		_check(_near(window.size, WindowState.base_size(window)),
			"Reset display sizes the window to the base viewport (got %s)" % window.size)
		_check(display_reset.has_focus(), "Reset display keeps focus")
		saved = WindowState.load_state(PANEL_SETTINGS_PATH)
		_check(not bool(saved["fullscreen"]) and not bool(saved["maximized"])
			and not bool(saved["integer_scaling"]) and _near(saved["size"], WindowState.base_size(window)),
			"Reset display saves windowed fractional mode at the base size (got %s, maximized %s, fullscreen %s, integer %s)" % [
				saved["size"], saved["maximized"], saved["fullscreen"], saved["integer_scaling"]])
	panel.queue_free()
	keeper.queue_free()
	opener.queue_free()
	sfx.queue_free()
	await process_frame
	_remove_settings()
	_remove_file(PANEL_SETTINGS_PATH)


## A resize writes the new size once the drag settles, and maximizing writes the mode without closing.
func _resize_phase() -> void:
	_remove_file(RESIZE_SETTINGS_PATH)
	var window := root
	window.mode = Window.MODE_WINDOWED
	window.size = Vector2i(800, 600)
	await create_timer(0.3).timeout

	var keeper := WindowState.new(RESIZE_SETTINGS_PATH)
	root.add_child(keeper)
	window.size = Vector2i(880, 620)
	await create_timer(0.7).timeout
	var state := WindowState.load_state(RESIZE_SETTINGS_PATH)
	_check(_near(state["size"], Vector2i(880, 620)),
		"a settled resize saves without closing (got %s)" % state["size"])

	window.mode = Window.MODE_MAXIMIZED
	await create_timer(0.5).timeout
	state = WindowState.load_state(RESIZE_SETTINGS_PATH)
	_check(bool(state["maximized"]) and not bool(state["fullscreen"])
		and _near(state["size"], Vector2i(880, 620)),
		"maximizing saves without closing (got %s, maximized %s)" % [state["size"], state["maximized"]])
	keeper.queue_free()
	await process_frame
	_remove_file(RESIZE_SETTINGS_PATH)


## A fullscreen change made outside Settings saves after the mode settles, in both directions.
func _native_fullscreen_phase() -> void:
	_remove_file(NATIVE_SETTINGS_PATH)
	var window := root
	window.mode = Window.MODE_WINDOWED
	window.size = Vector2i(1000, 700)
	await create_timer(0.3).timeout

	var keeper := WindowState.new(NATIVE_SETTINGS_PATH)
	root.add_child(keeper)
	window.mode = Window.MODE_FULLSCREEN
	await create_timer(1.0).timeout
	var state := WindowState.load_state(NATIVE_SETTINGS_PATH)
	_check(bool(state["fullscreen"]) and not bool(state["maximized"]),
		"native fullscreen entry saves without Settings")

	window.mode = Window.MODE_WINDOWED
	await create_timer(1.0).timeout
	state = WindowState.load_state(NATIVE_SETTINGS_PATH)
	_check(not bool(state["fullscreen"]), "native fullscreen exit saves without Settings")
	keeper.queue_free()
	await process_frame
	_remove_file(NATIVE_SETTINGS_PATH)


## The fullscreen shortcut works with Settings both closed and open, saving in each direction.
func _shortcut_phase() -> void:
	var path := "user://shortcut_state_test.cfg"
	_remove_file(path)
	var window := root
	window.mode = Window.MODE_WINDOWED
	window.size = Vector2i(1280, 720)
	await create_timer(0.3).timeout

	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	main.set("settings_path", path)
	main.set("save_path", "user://windowed_shortcut_save.json")
	root.add_child(main)
	await create_timer(0.4).timeout
	(main.find_child("main_menu_new_tower_button", true, false) as Button).pressed.emit()

	_press_action(main, &"toggle_fullscreen")
	await create_timer(1.2).timeout
	_check(_mode_ok(true), "the fullscreen shortcut enters fullscreen")
	var state := WindowState.load_state(path)
	_check(bool(state["fullscreen"]), "the fullscreen shortcut saves without closing")

	var settings := main.find_child("settings_button", true, false) as Button
	settings.pressed.emit()
	await create_timer(0.2).timeout
	var toggle := main.find_child("fullscreen_toggle", true, false) as Button
	_check(toggle.text.begins_with("Fullscreen: On"), "Settings shows the shortcut's mode")
	_press_action(main, &"toggle_fullscreen")
	await create_timer(1.2).timeout
	_check(window.mode == Window.MODE_WINDOWED, "the fullscreen shortcut leaves fullscreen")
	_check(toggle.text.begins_with("Fullscreen: Off"),
		"an open Settings panel follows the fullscreen shortcut")
	state = WindowState.load_state(path)
	_check(not bool(state["fullscreen"]), "leaving fullscreen by shortcut saves without closing")

	main.queue_free()
	await process_frame
	_remove_file(path)


func _press_action(main: Node, action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	main.call("_unhandled_input", event)


func _near(a: Vector2i, b: Vector2i) -> bool:
	return absi(a.x - b.x) <= 2 and absi(a.y - b.y) <= 2


func _phase() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--phase="):
			return arg.trim_prefix("--phase=")
	return ""


func _remove_settings() -> void:
	_remove_file(SETTINGS_PATH)


func _remove_file(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _check(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _fail(message: String) -> void:
	_failures.append(message)


func _finish() -> void:
	if _failures.is_empty():
		print("[windowed] PASS")
		quit(0)
		return
	for failure in _failures:
		printerr("[windowed] FAIL: ", failure)
	quit(1)
