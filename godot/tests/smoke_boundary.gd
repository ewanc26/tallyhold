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
