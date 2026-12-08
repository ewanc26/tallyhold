class_name SidebarLevers
extends RefCounted
## The sidebar's two economy levers: the build-kind picker (what the build button places) and the rent level (what
## residents pay, and how content they stay). Each button shows its current value and changes it when pressed.
## Commands go through the core. Their results go to `on_result`, and the picker asks for a redraw through `on_changed`
## so its price refreshes at once. Presentation only.

var _core: Node
var _on_result: Callable
var _on_changed: Callable
var _picker := BuildPicker.new()
var _kind_buttons: Array[Button] = []
var _rent_button: Button
var _rent_level := 0
var _rent_levels: Array = []


func _init(core: Node, on_result: Callable, on_changed: Callable) -> void:
	_core = core
	_on_result = on_result
	_on_changed = on_changed


## The six buttons in sidebar order: the kind cycle back, the build, the kind cycle forward, the rent, and the two
## elevator purchases. `make_button` is the view's button factory, so these join its focus and sound handling.
func make_buttons(make_button: Callable) -> Array[Button]:
	var prev_kind: Button = make_button.call("", "prev_build_kind_button", _move_build_kind.bind(-1))
	var build: Button = make_button.call("", "build_selected_button", _on_build_selected_pressed)
	var next_kind: Button = make_button.call("", "next_build_kind_button", _move_build_kind.bind(1))
	_rent_button = make_button.call("", "rent_button", _on_rent_pressed)
	var capacity: Button = make_button.call("Upgrade elevator capacity", "elevator_capacity_button", _on_capacity_pressed)
	var car: Button = make_button.call("Add elevator car", "elevator_car_button", _on_car_pressed)
	_kind_buttons = [prev_kind, build, next_kind]
	return [prev_kind, build, next_kind, _rent_button, capacity, car]


## Writes the kind labels, and the rent label when the snapshot has rent levels. Call after the buttons are in the
## sidebar: the build button prices its kind through its row.
func show(snapshot: Dictionary = {}) -> void:
	label_kinds()
	_rent_levels = snapshot.get("rent_levels", [])
	_rent_level = int(snapshot.get("rent_level", 0))
	if _rent_levels.is_empty():
		return
	var level: Dictionary = _rent_levels[clampi(_rent_level, 0, _rent_levels.size() - 1)]
	var mood := int(level["satisfaction"])
	_rent_button.text = "Rent %d each, mood %s a day" % [int(level["rent"]), ("+%d" % mood) if mood > 0 else str(mood)]


func label_kinds() -> void:
	_picker.apply(_kind_buttons)


func _move_build_kind(step: int) -> void:
	_picker.move(step)
	label_kinds()
	_on_changed.call(_core.Snapshot())


func _on_build_selected_pressed() -> void:
	var kind := _picker.selected()
	_on_result.call("Build %s" % kind, _core.PlaceFloor(kind), &"build")


## Cycles to the next rent level, wrapping. The core rejects a level it does not know, and the result says so.
func _on_rent_pressed() -> void:
	if _rent_levels.is_empty():
		return
	var next := posmod(_rent_level + 1, _rent_levels.size())
	_on_result.call("Rent %d each" % int(_rent_levels[next]["rent"]), _core.SetRentLevel(next))


func _on_capacity_pressed() -> void:
	_on_result.call("Elevator capacity", _core.UpgradeElevatorCapacity())


func _on_car_pressed() -> void:
	_on_result.call("Elevator car", _core.AddElevatorCar())
