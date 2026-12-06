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
var _build_kinds: Array[String] = []
var _build_kind_index := 0
var _build_selected_button: Button


func _ready() -> void:
	InputDefaults.install()
	_sfx = SfxPlayer.new()
	add_child(_sfx)
	_sfx.load_index(SFX_INDEX)
	_build_ui()
	_core.DayResolved.connect(_on_day_resolved)
	_core.NewGame(SEED)
	_load_build_kinds()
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
	var office := _make_button("Build office", "place_office_button",
		func(): _show_result("Build office", _core.PlaceFloor("office"), &"build"))
	var cafe := _make_button("Build cafe", "place_cafe_button",
		func(): _show_result("Build cafe", _core.PlaceFloor("cafe"), &"build"))
	var upgrade := _make_button("Upgrade elevator  [%s]" % InputDefaults.hint(&"upgrade_elevator"),
		"upgrade_elevator_button", func(): _show_result("Upgrade elevator", _core.UpgradeElevator()))
	for b in [end_day, build, park, office, cafe, upgrade]:
		buttons.add_child(b)

	var build_picker := HBoxContainer.new()
	column.add_child(build_picker)
	var prev_kind := _make_button("< Kind", "prev_build_kind_button", _select_prev_build_kind)
	_build_selected_button = _make_button("Build selected: %s" % _selected_build_kind(), "build_selected_button", _on_build_selected_pressed)
	var next_kind := _make_button("Kind >", "next_build_kind_button", _select_next_build_kind)
	build_picker.add_child(prev_kind)
	build_picker.add_child(_build_selected_button)
	build_picker.add_child(next_kind)

	var manage := HBoxContainer.new()
	column.add_child(manage)
	var restock := _make_button("Restock shop", "restock_shop_button", _on_restock_pressed)
	var staff := _make_button("Staff office", "staff_office_button", _on_staff_pressed)
	manage.add_child(restock)
	manage.add_child(staff)
	var persistence := HBoxContainer.new()
	column.add_child(persistence)
	var save := _make_button("Save game", "save_game_button",
		func(): _show_result("Save game", _core.SaveGame(SAVE_PATH), &"save"))
	var load_button := _make_button("Load game", "load_game_button", _on_load_pressed)
	persistence.add_child(save)
	persistence.add_child(load_button)
	FocusGrid.link_rows([[end_day, build, park, office, cafe, upgrade], [prev_kind, _build_selected_button, next_kind], [restock, staff], [save, load_button]])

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


## Restocks the first shop that needs it (out of stock, else the lowest stock). The command checks the rest.
func _on_restock_pressed() -> void:
	var snapshot: Dictionary = _core.Snapshot()
	var target := _pick_floor(snapshot, "shop", true)
	if target.is_empty():
		_message.text = "Restock shop: no shop to restock"
		return
	_show_result("Restock shop (floor %d)" % int(target["id"]), _core.RestockShop(int(target["id"])))


## Staffs the first office with an open post. The command checks the rest.
func _on_staff_pressed() -> void:
	var snapshot: Dictionary = _core.Snapshot()
	var target := _pick_floor(snapshot, "office", false)
	if target.is_empty():
		_message.text = "Staff office: no office with an open post"
		return
	_show_result("Staff office (floor %d)" % int(target["id"]), _core.StaffOffice(int(target["id"])))


## Finds a floor to act on. For shops, prefer one that is out of stock, else the lowest stock. For offices, one with
## an open post. Returns an empty dictionary when none qualifies.
func _pick_floor(snapshot: Dictionary, kind_group: String, by_stock: bool) -> Dictionary:
	var best := {}
	var best_key := 999999
	for floor_data in snapshot.get("floors", []):
		if typeof(floor_data) != TYPE_DICTIONARY:
			continue
		if kind_group == "office":
			var jobs := int(floor_data.get("jobs", 0))
			var filled := int(floor_data.get("filled", 0))
			if jobs <= 0 or filled >= jobs:
				continue
			var open_posts := jobs - filled
			if best.is_empty() or open_posts > best_key:
				best = floor_data
				best_key = open_posts
		elif by_stock:
			if not bool(floor_data.get("is_shop", false)):
				# Backward-compatible fallback for snapshots without the flag.
				var kind := str(floor_data.get("kind", ""))
				if kind in ["home", "office", "park", "unknown"]:
					continue
			var stock := int(floor_data.get("stock", 0))
			# Prefer out of stock (key 0), else lowest stock.
			var key := 0 if stock == 0 else stock + 1
			if best.is_empty() or key < best_key:
				best = floor_data
				best_key = key
	return best


func _load_build_kinds() -> void:
	_build_kinds = _discover_build_kinds()
	_build_kind_index = 0
	_update_build_selected_button()


func _discover_build_kinds() -> Array[String]:
	var kinds: Array[String] = []
	var root := ProjectSettings.globalize_path("res://").path_join("../data").simplify_path()

	var balance_path := root.path_join("balance/spike.json")
	if FileAccess.file_exists(balance_path):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(balance_path))
		if typeof(parsed) == TYPE_DICTIONARY:
			var floors: Variant = (parsed as Dictionary).get("floors", {})
			if typeof(floors) == TYPE_DICTIONARY:
				var floor_names := (floors as Dictionary).keys()
				floor_names.sort()
				for name in floor_names:
					kinds.append(str(name))

	var shops_dir := root.path_join("shops")
	var shop_names: Array[String] = []
	for file_name in DirAccess.get_files_at(shops_dir):
		if file_name.ends_with(".json"):
			shop_names.append(file_name.trim_suffix(".json"))
	shop_names.sort()
	for name in shop_names:
		if not kinds.has(name):
			kinds.append(name)

	if kinds.is_empty():
		kinds.append("home")
	return kinds


func _selected_build_kind() -> String:
	if _build_kinds.is_empty():
		return "home"
	return _build_kinds[clampi(_build_kind_index, 0, _build_kinds.size() - 1)]


func _select_prev_build_kind() -> void:
	if _build_kinds.is_empty():
		return
	_build_kind_index = posmod(_build_kind_index - 1, _build_kinds.size())
	_update_build_selected_button()


func _select_next_build_kind() -> void:
	if _build_kinds.is_empty():
		return
	_build_kind_index = posmod(_build_kind_index + 1, _build_kinds.size())
	_update_build_selected_button()


func _update_build_selected_button() -> void:
	if _build_selected_button != null:
		_build_selected_button.text = "Build selected: %s" % _selected_build_kind()


func _on_build_selected_pressed() -> void:
	var kind := _selected_build_kind()
	_show_result("Build %s" % kind, _core.PlaceFloor(kind), &"build")


func _show_result(label: String, result: Dictionary, on_accept: StringName = &"") -> void:
	_message.text = "%s: %s (%s)" % [label, "accepted" if result["accepted"] else "rejected", result["reason"]]
	if not result["accepted"]:
		_sfx.play(&"ui_error")
	elif on_accept != &"":
		_sfx.play(on_accept)
