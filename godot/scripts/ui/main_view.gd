extends Control
## Spike view. Renders what SimCore reports and holds no game state of its own.
## Every button has explicit focus neighbours (FocusGrid), and focus is restored after each rebuild.

const SEED := 20260512
const SAVE_PATH := "user://save.json"
const SFX_INDEX := "res://assets/sfx/index.json"

@onready var _core: Node = $SimCore

var _header: Label
var _message: Label
var _lobby: LobbyPanel
var _floors: HBoxContainer
var _default_focus: Button
var _sfx: SfxPlayer
var _buttons: Array[Button] = []


func _ready() -> void:
	InputDefaults.install()
	_sfx = SfxPlayer.new()
	add_child(_sfx)
	_sfx.load_index(SFX_INDEX)
	_build_ui()
	_core.DayResolved.connect(_on_day_resolved)
	_core.NewGame(SEED)
	_refresh(_core.Snapshot())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("end_day"):
		_core.EndDay()
	elif event.is_action_pressed("place_home"):
		_show_result("Place home", _core.PlaceFloor("home"), &"build")
	elif event.is_action_pressed("upgrade_elevator"):
		_show_result("Upgrade elevator", _core.UpgradeElevator())


func _build_ui() -> void:
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 24)
	add_child(column)

	_header = Label.new()
	_header.add_theme_font_size_override("font_size", 28)
	column.add_child(_header)

	_lobby = LobbyPanel.new()
	column.add_child(_lobby)

	_floors = HBoxContainer.new()
	_floors.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_floors)

	var buttons := HBoxContainer.new()
	column.add_child(buttons)
	var end_day := _make_button("End day  [%s]" % InputDefaults.hint(&"end_day"), "end_day_button",
		func(): _core.EndDay())
	var build := _make_button("Build home  [%s]" % InputDefaults.hint(&"place_home"), "place_home_button",
		func(): _show_result("Build home", _core.PlaceFloor("home"), &"build"))
	var park := _make_button("Build park", "place_park_button",
		func(): _show_result("Build park", _core.PlaceFloor("park"), &"build"))
	var upgrade := _make_button("Upgrade elevator  [%s]" % InputDefaults.hint(&"upgrade_elevator"),
		"upgrade_elevator_button", func(): _show_result("Upgrade elevator", _core.UpgradeElevator()))
	for b in [end_day, build, park, upgrade]:
		buttons.add_child(b)
	var persistence := HBoxContainer.new()
	column.add_child(persistence)
	var save := _make_button("Save game", "save_game_button",
		func(): _show_result("Save game", _core.SaveGame(SAVE_PATH), &"save"))
	var load := _make_button("Load game", "load_game_button", _on_load_pressed)
	persistence.add_child(save)
	persistence.add_child(load)
	FocusGrid.link_rows([[end_day, build, park, upgrade], [save, load]])

	_message = Label.new()
	column.add_child(_message)

	# Controller-only play: focus the first action so the d-pad and A reach the menu.
	_default_focus = end_day
	_default_focus.grab_focus()
	# Connected after the first grab, so starting the view does not play a move sound.
	for b in _buttons:
		b.focus_entered.connect(_sfx.play.bind(&"ui_move"))


func _make_button(text: String, node_name: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.custom_minimum_size = Vector2(240, 48)
	b.pressed.connect(_sfx.play.bind(&"ui_accept"))
	b.pressed.connect(on_press)
	_buttons.append(b)
	return b


func _on_day_resolved(payload: Dictionary) -> void:
	var report: Dictionary = payload["report"]
	_sfx.play(&"day_end")
	if int(report["income"]) > 0:
		_sfx.play(&"coin")
	if int(report["elevator_trips"]) > 0:
		_sfx.play(&"elevator_ding")
	print("[Tallyhold] day resolved: day=%d trips=%d arrivals=%d income=%d" % [
		payload["day"], report["elevator_trips"], report["arrivals"], report["income"]])
	_refresh(payload["snapshot"])
	_lobby.run_day(int(report["elevator_trips"]))


func _refresh(snapshot: Dictionary) -> void:
	_header.text = "Tallyhold  -  Day %d  -  Coins %d  -  Elevator speed %d" % [
		snapshot["day"], snapshot["coins"], snapshot["elevator_speed"]]
	_lobby.set_speed(int(snapshot["elevator_speed"]))

	var previous: Control = get_viewport().gui_get_focus_owner()
	# Detach before freeing, so the old panels are gone from the tree at once.
	for child in _floors.get_children():
		_floors.remove_child(child)
		child.queue_free()
	for floor_data in snapshot.get("floors", []):
		_floors.add_child(FloorPanel.build(floor_data, snapshot.get("residents", [])))
	_restore_focus(previous)


## Focus must never fall to nothing after a rebuild: put it back on the same control, or on the default action.
func _restore_focus(previous: Control) -> void:
	if is_instance_valid(previous) and previous.is_inside_tree() and previous.focus_mode != Control.FOCUS_NONE:
		previous.grab_focus()
	else:
		_default_focus.grab_focus()


## A load replaces the whole game, so the view redraws from the new snapshot. A load from the backup says so.
func _on_load_pressed() -> void:
	var result: Dictionary = _core.LoadGame(SAVE_PATH)
	if result["accepted"]:
		_sfx.play(&"load")
		_refresh(_core.Snapshot())
		var from_backup := "  (from backup: %s)" % result["detail"] if result["source"] == "backup" else ""
		_message.text = "Load game: accepted%s" % from_backup
	else:
		_message.text = "Load game: rejected (%s)" % result["reason"]
		_sfx.play(&"ui_error")


func _show_result(label: String, result: Dictionary, on_accept: StringName = &"") -> void:
	_message.text = "%s: %s (%s)" % [label, "accepted" if result["accepted"] else "rejected", result["reason"]]
	if not result["accepted"]:
		_sfx.play(&"ui_error")
	elif on_accept != &"":
		_sfx.play(on_accept)
