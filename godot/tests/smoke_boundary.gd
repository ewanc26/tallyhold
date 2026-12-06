extends SceneTree
## Headless smoke test for the C#-to-GDScript boundary and the controller bindings.
## Run: godot --headless --path godot -s res://tests/smoke_boundary.gd ; echo $?
## Exit code 0 means pass. Timings are printed for information only and are not asserted.

const MAIN_SCENE := "res://scenes/main/main.tscn"
const SNAPSHOT_CALLS := 1000
const END_DAY_CALLS := 200

var _failures: Array[String] = []


func _initialize() -> void:
	await process_frame
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	var core: Node = main.get_node("SimCore")

	InputDefaults.install()
	_check_controller_bindings()
	_check_default_bindings_file()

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

	_check(main.is_inside_tree(), "scene is in the tree")
	_check(not _focus_is_null(main), "a button has focus for gamepad navigation")
	_check_floor_kinds(main)
	await _check_focus_neighbours(main)
	_check_focus_restore(main, core)
	_check_hold_to_confirm()
	_check_animation_clips()
	_check_lobby_and_park(main)
	_check_save_and_load(main)
	_check_sound_effects()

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


## Every action the bindings file names must have a gamepad event in the file and in the InputMap,
## every name must parse, and installing twice must not duplicate events.
func _check_default_bindings_file() -> void:
	var actions: Dictionary = InputDefaults.load_bindings().get("actions", {})
	_check(not actions.is_empty(), "default_bindings.json loads and names actions")
	for action_name in actions:
		var entry: Dictionary = actions[action_name]
		var gamepad: Array = entry.get("gamepad", [])
		_check(not gamepad.is_empty(), "%s has at least one gamepad event in the file" % action_name)
		_check(_has_joypad_event(StringName(action_name)), "%s has a gamepad event in the InputMap" % action_name)
		for event_name in gamepad:
			_check(InputEventParser.gamepad_event(str(event_name)) != null, "gamepad name '%s' parses" % event_name)
	_check(InputDefaults.hold_to_confirm_ms() > 0, "holdToConfirmMs is read from data and is positive")

	var before := InputMap.action_get_events(&"end_day").size()
	InputDefaults.install()
	_check(InputMap.action_get_events(&"end_day").size() == before, "installing bindings twice adds no duplicate events")


func _has_joypad_event(action: StringName) -> bool:
	if not InputMap.has_action(action):
		return false
	for ev in InputMap.action_get_events(action):
		if ev is InputEventJoypadButton or ev is InputEventJoypadMotion:
			return true
	return false


func _focus_is_null(main: Node) -> bool:
	return main.get_viewport().gui_get_focus_owner() == null


## A kind the view does not know must render with its name shown, and must not crash the view.
func _check_floor_kinds(main: Node) -> void:
	var odd := FloorPanel.build({"id": 9, "kind": "observatory", "capacity": 2, "occupants": 1},
		[{"id": 4, "home_floor_id": 9, "satisfaction": 55}])
	_check(_label_texts(odd).any(func(t: String) -> bool: return t.contains("observatory")),
		"an unknown floor kind names itself on its panel")
	odd.free()
	var bare := FloorPanel.build({}, [{}])
	_check(bare != null, "a floor with no fields builds a panel")
	bare.free()

	var snapshot := {
		"day": 3, "coins": 10, "elevator_speed": 3, "residents": [],
		"floors": [{"id": 1, "kind": "observatory", "capacity": 2, "occupants": 0}],
	}
	main.call("_refresh", snapshot)
	_check(_label_texts(main).any(func(t: String) -> bool: return t.contains("observatory")),
		"the view renders an unknown floor kind without crashing")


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
	var fountains := _players_in(park)
	_check(fountains.size() == 1 and fountains[0].clip_id() == "amenity.fountain_water",
		"a park shows its fountain")
	_check(fountains.size() == 1 and fountains[0].layer_count() == 1, "the fountain is one animated layer")
	park.free()

	var panel := FloorPanel.build({"id": 1, "kind": "home", "capacity": 2, "occupants": 2},
		[{"id": 7, "home_floor_id": 1, "satisfaction": 60, "job_floor_id": 2},
		 {"id": 8, "home_floor_id": 1, "satisfaction": 60, "job_floor_id": -1}])
	var clips := _players_in(panel).map(func(p: ClipPlayer) -> String: return p.clip_id())
	_check(clips.has("citizen.walk") and clips.has("citizen.idle"),
		"a resident with a job walks and one without stands idle")
	panel.free()

	var shop_panel := FloorPanel.build({"id": 5, "kind": "cafe", "capacity": 0, "occupants": 0, "stock": 30, "demand": 40, "jobs": 0, "filled": 0}, [])
	_check(_label_texts(shop_panel).any(func(t: String) -> bool: return t.contains("Stock: 30") and t.contains("Demand: 40")),
		"a shop panel shows stock and demand")
	shop_panel.free()
	var office_panel := FloorPanel.build({"id": 6, "kind": "office", "capacity": 0, "occupants": 0, "stock": 0, "demand": 0, "jobs": 2, "filled": 1}, [])
	_check(_label_texts(office_panel).any(func(t: String) -> bool: return t.contains("Jobs: 1 / 2 filled")),
		"an office panel shows staffing")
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
	root.remove_child(sfx)
	sfx.free()


func _remove_saves(path: String) -> void:
	for suffix in ["", ".bak", ".tmp", ".corrupt"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
