# Optional screenshot harness. Active only when requested via environment variables.
# - TALLYHOLD_SCREENSHOT=/path.png : single capture after N frames (TALLYHOLD_SCREENSHOT_FRAMES, default 45).
# - TALLYHOLD_CAPTURE_STATES=1 : capture day0 / home / park / shop / resident / office / staffed / after-end-day /
#   second resident / second staffed / restock / restocked-day, then six commute frames across a day's car run
#   (13_commute_a to 18_commute_f), into TALLYHOLD_SHOT_DIR (default /tmp).
# No-op in normal runs.
extends Node

var _mode: String = ""
var _target_path: String = ""
var _frames_left: int = 0

# Sequence mode state.
var _shot_dir: String = "/tmp"
var _steps: Array = []
var _step_idx: int = 0
var _step_frames: int = 0

func _ready() -> void:
	var single := OS.get_environment("TALLYHOLD_SCREENSHOT")
	if single != "":
		_mode = "single"
		_target_path = single
		var frames := OS.get_environment("TALLYHOLD_SCREENSHOT_FRAMES")
		_frames_left = int(frames) if frames != "" else 45
		if _frames_left < 1:
			_frames_left = 1
		return
	if OS.get_environment("TALLYHOLD_CAPTURE_STATES") == "1":
		_mode = "sequence"
		_shot_dir = OS.get_environment("TALLYHOLD_SHOT_DIR")
		if _shot_dir == "":
			_shot_dir = "/tmp"
		_steps = [
			{"name": "00_main_menu", "action": Callable(self, "_act_none"), "delay": 45},
			{"name": "01_day0", "action": Callable(self, "_act_start"), "delay": 45},
			{"name": "02_after_build", "action": Callable(self, "_act_home"), "delay": 45},
			{"name": "03_after_park", "action": Callable(self, "_act_park"), "delay": 45},
			{"name": "04_after_shop", "action": Callable(self, "_act_shop"), "delay": 45},
			# Two days bring the first resident and enough coins for the office.
			{"name": "05_after_two_days", "action": Callable(self, "_act_two_days"), "delay": 120},
			{"name": "06_after_office", "action": Callable(self, "_act_office"), "delay": 45},
			{"name": "07_after_staff", "action": Callable(self, "_act_staff"), "delay": 45},
			{"name": "08_after_end_day", "action": Callable(self, "_act_end_day"), "delay": 120},
			# Two more days bring the second resident.
			{"name": "09_after_five_days", "action": Callable(self, "_act_two_days"), "delay": 120},
			{"name": "10_after_second_staff", "action": Callable(self, "_act_staff"), "delay": 45},
			{"name": "11_after_restock", "action": Callable(self, "_act_restock"), "delay": 45},
			{"name": "12_after_restock_day", "action": Callable(self, "_act_end_day"), "delay": 120},
			# Mid-day captures across the car's run: commuters should leave home floors and reach their desks.
			{"name": "13_commute_a", "action": Callable(self, "_act_end_day"), "delay": 12},
			{"name": "14_commute_b", "action": Callable(self, "_act_none"), "delay": 12},
			{"name": "15_commute_c", "action": Callable(self, "_act_none"), "delay": 12},
			{"name": "16_commute_d", "action": Callable(self, "_act_none"), "delay": 12},
			{"name": "17_commute_e", "action": Callable(self, "_act_none"), "delay": 12},
			{"name": "18_commute_f", "action": Callable(self, "_act_none"), "delay": 12},
		]
		_step_idx = 0
		_steps[0]["action"].call()
		_step_frames = int(_steps[0]["delay"])
		return
	queue_free()

func _process(_delta: float) -> void:
	if _mode == "single":
		_frames_left -= 1
		if _frames_left > 0:
			return
		_capture(_target_path)
		return
	if _mode == "sequence":
		_step_frames -= 1
		if _step_frames > 0:
			return
		var step: Dictionary = _steps[_step_idx]
		var out_path := "%s/tallyhold_%s.png" % [_shot_dir, step["name"]]
		_capture(out_path)
		_step_idx += 1
		if _step_idx >= _steps.size():
			print("SCREENSHOT_SEQUENCE_DONE")
			get_tree().quit(0)
			return
		var next_step: Dictionary = _steps[_step_idx]
		next_step["action"].call()
		_step_frames = int(next_step["delay"])

func _capture(path: String) -> void:
	var vp := get_viewport()
	if vp == null:
		push_error("screenshotter: no viewport")
		get_tree().quit(1)
		return
	var img := vp.get_texture().get_image()
	if img == null:
		push_error("screenshotter: viewport texture unavailable (headless run?)")
		get_tree().quit(1)
		return
	var err := img.save_png(path)
	if err != OK:
		push_error("screenshotter: save_png failed: %d" % err)
		get_tree().quit(1)
		return
	print("SCREENSHOT_SAVED:", path)

func _act_none() -> void:
	pass

func _act_start() -> void:
	_press("main_menu_new_tower_button")

func _act_home() -> void:
	_press("place_home_button")

func _act_park() -> void:
	_press("place_park_button")

## Shops have no dedicated button; drive the sim and the same result path the build picker uses.
func _act_shop() -> void:
	var main := get_tree().root.get_node_or_null("Main")
	if main == null:
		push_error("screenshotter: Main not found")
		return
	var core: Node = main.get_node("SimCore")
	var result: Dictionary = core.call("PlaceFloor", "bakery")
	main.call("_show_result", "Build bakery", result, &"build")

func _press(node_name: String) -> void:
	var main := get_tree().root.get_node_or_null("Main")
	if main == null:
		push_error("screenshotter: Main not found")
		return
	var button := main.find_child(node_name, true, false) as Button
	if button == null:
		push_error("screenshotter: %s not found" % node_name)
		return
	button.pressed.emit()

func _act_office() -> void:
	_press("place_office_button")

func _act_staff() -> void:
	_press("staff_office_button")

func _act_restock() -> void:
	_press("restock_shop_button")

func _act_two_days() -> void:
	_end_day()
	_end_day()

func _act_end_day() -> void:
	_end_day()

func _end_day() -> void:
	var main := get_tree().root.get_node_or_null("Main")
	if main == null:
		push_error("screenshotter: Main not found")
		return
	var core: Node = main.get_node("SimCore")
	core.call("EndDay")
