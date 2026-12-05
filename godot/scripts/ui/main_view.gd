extends Control
## Spike view. Renders what SimCore reports and holds no game state of its own.

const SEED := 20260512

@onready var _core: Node = $SimCore

var _header: Label
var _message: Label
var _floors: HBoxContainer


func _ready() -> void:
	InputDefaults.install()
	_build_ui()
	_core.DayResolved.connect(_on_day_resolved)
	_core.NewGame(SEED)
	_refresh(_core.Snapshot())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("end_day"):
		_core.EndDay()
	elif event.is_action_pressed("place_home"):
		_show_result("Place home", _core.PlaceFloor("home"))
	elif event.is_action_pressed("upgrade_elevator"):
		_show_result("Upgrade elevator", _core.UpgradeElevator())


func _build_ui() -> void:
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 24)
	add_child(column)

	_header = Label.new()
	_header.add_theme_font_size_override("font_size", 28)
	column.add_child(_header)

	_floors = HBoxContainer.new()
	_floors.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_floors)

	var buttons := HBoxContainer.new()
	column.add_child(buttons)
	buttons.add_child(_make_button("End day  [%s]" % InputDefaults.hint(&"end_day"), func(): _core.EndDay()))
	buttons.add_child(_make_button("Build home  [%s]" % InputDefaults.hint(&"place_home"), func(): _show_result("Build home", _core.PlaceFloor("home"))))
	buttons.add_child(_make_button("Upgrade elevator  [%s]" % InputDefaults.hint(&"upgrade_elevator"), func(): _show_result("Upgrade elevator", _core.UpgradeElevator())))

	_message = Label.new()
	column.add_child(_message)

	# Controller-only play: focus the first action so the d-pad and A reach the menu.
	buttons.get_child(0).grab_focus()


func _make_button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(240, 48)
	b.pressed.connect(on_press)
	return b


func _on_day_resolved(payload: Dictionary) -> void:
	var report: Dictionary = payload["report"]
	print("[Tallyhold] day resolved: day=%d trips=%d arrivals=%d income=%d" % [
		payload["day"], report["elevator_trips"], report["arrivals"], report["income"]])
	_refresh(payload["snapshot"])


func _refresh(snapshot: Dictionary) -> void:
	_header.text = "Tallyhold  -  Day %d  -  Coins %d  -  Elevator speed %d" % [
		snapshot["day"], snapshot["coins"], snapshot["elevator_speed"]]

	for child in _floors.get_children():
		child.queue_free()
	for floor_data in snapshot["floors"]:
		_floors.add_child(_floor_panel(floor_data, snapshot["residents"]))


func _floor_panel(floor_data: Dictionary, residents: Array) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	panel.add_child(box)

	var title := Label.new()
	title.text = "Floor %d: %s  (%d / %d)" % [floor_data["id"], floor_data["kind"], floor_data["occupants"], floor_data["capacity"]]
	box.add_child(title)

	for r in residents:
		if r["home_floor_id"] != floor_data["id"]:
			continue
		var line := Label.new()
		line.text = "Resident %d  satisfaction %d  %s" % [r["id"], r["satisfaction"], _status_icon(r["satisfaction"])]
		box.add_child(line)
	return panel


## Status is shown with a symbol as well as colour, so it reads without colour (brief section 4).
func _status_icon(satisfaction: int) -> String:
	if satisfaction >= 60:
		return "[+] content"
	if satisfaction >= 40:
		return "[=] settled"
	return "[!] unhappy"


func _show_result(label: String, result: Dictionary) -> void:
	_message.text = "%s: %s (%s)" % [label, "accepted" if result["accepted"] else "rejected", result["reason"]]
