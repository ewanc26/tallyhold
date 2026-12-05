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
