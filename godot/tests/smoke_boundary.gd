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


func _has_joypad_event(action: StringName) -> bool:
	if not InputMap.has_action(action):
		return false
	for ev in InputMap.action_get_events(action):
		if ev is InputEventJoypadButton or ev is InputEventJoypadMotion:
			return true
	return false


func _focus_is_null(main: Node) -> bool:
	return main.get_viewport().gui_get_focus_owner() == null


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
