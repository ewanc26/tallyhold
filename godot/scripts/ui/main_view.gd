extends Control
## Spike view. Renders what SimCore reports and holds no game state of its own.
## Every button has explicit focus neighbours (FocusGrid), and focus is restored after each rebuild.

const SEED := 20260512
const SFX_INDEX := "res://assets/sfx/index.json"

var settings_path := "user://settings.cfg"
var save_path := "user://save.json"

@onready var _core: Node = $SimCore

var _header: TowerHeader
var _demand: DemandReadout
var _budget: BudgetReadout
var _message: StatusLine
var _shaft: TowerShaft
var _tower_scroll: ScrollContainer
var _floors: VBoxContainer
var _last_floor_count := 0
## The residents from the last snapshot, and the day's commute.
var _residents: Array = []
var _commute := Commute.new()
var _default_focus: Button
var _sfx: SfxPlayer
var _settings_button: Button
var _pause_button: Button
var _game_column: VBoxContainer
var _menus: MenuController
var _settings: SettingsLayer
var _animation: AnimationSpeed
var _ui_options: UiOptions
var _remap: RemapLayer
var _bindings: InputBindings
var _window_state: WindowState
var _hint_buttons := {}
var _buttons: Array[Button] = []
var _levers: SidebarLevers
var _debug: DebugOverlay


func _ready() -> void:
	_bindings = InputBindings.new(settings_path)
	_bindings.install()
	_bindings.changed.connect(_refresh_hints)
	_window_state = WindowState.new(settings_path)
	add_child(_window_state)
	_sfx = SfxPlayer.new()
	add_child(_sfx)
	_sfx.load_index(SFX_INDEX)
	_sfx.load_settings(settings_path)
	_ui_options = UiOptions.new()
	_ui_options.load_settings(settings_path)
	UiText.bind(self, _ui_options)
	_sfx.changed.connect(_sfx.save_settings)
	_build_ui()
	_core.DayResolved.connect(_on_day_resolved)
	_core.NewGame(SEED)
	_refresh(_core.Snapshot())
	_menus.open_main()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fullscreen"):
		_window_state.toggle_fullscreen()
		if _settings != null and _settings.visible:
			_settings.sync_display()
		return
	if _settings != null and _settings.visible:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("open_settings"):
			_settings.close()
		return
	if _remap != null and _remap.visible:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("open_settings"):
			_remap.close()
		return
	if _menus != null and _menus.slots_open():
		if event.is_action_pressed("ui_cancel"):
			_menus.close_slots()
		return
	if _menus != null and _menus.credits_open():
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("open_settings"):
			_menus.close_credits()
		return
	if _menus != null and _menus.main_menu_open():
		if event.is_action_pressed("open_settings"):
			_open_settings(_menus.main_menu_button(&"settings"))
		return
	if _menus != null and _menus.pause_open():
		if event.is_action_pressed("ui_cancel"):
			_menus.close_pause()
		elif event.is_action_pressed("open_settings"):
			_open_settings(_menus.pause_menu_button(&"settings"))
		return
	if event.is_action_pressed("open_settings"):
		_open_settings()
	elif event.is_action_pressed("ui_cancel"):
		_menus.open_pause(_pause_button)
	elif event.is_action_pressed("end_day"):
		_core.EndDay()
	elif event.is_action_pressed("place_home"):
		_show_result("Place home", _core.PlaceFloor("home"), &"build")
	elif event.is_action_pressed("upgrade_elevator"):
		_show_result("Upgrade elevator speed", _core.UpgradeElevator())


func _build_ui() -> void:
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 24)
	add_child(column)
	_game_column = column

	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 6)
	column.add_child(top_bar)
	# One row for the two signals, so the tower keeps its height.
	var signals := HBoxContainer.new()
	signals.add_theme_constant_override("separation", 40)
	_demand = DemandReadout.new()
	_budget = BudgetReadout.new()
	signals.add_child(_demand)
	signals.add_child(_budget)
	column.add_child(signals)

	_header = TowerHeader.new()
	_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(_header)

	_settings_button = _make_button("Settings  [%s]" % _bindings.hint(&"open_settings"), "settings_button", _open_settings)
	_settings_button.custom_minimum_size = Vector2(200, 32)
	_settings_button.icon = UiIcon.texture("gear")
	_settings_button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_settings_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	_settings_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_bar.add_child(_settings_button)

	# The tower occupies the left: one shaft column, floors stacked upward, lobby below floor 1.
	# Controls sit in a sidebar so the tower gets the full height of the window.
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)

	_tower_scroll = ScrollContainer.new()
	_tower_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tower_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tower_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tower_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	body.add_child(_tower_scroll)

	var tower := HBoxContainer.new()
	tower.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tower.add_theme_constant_override("separation", 4)
	_tower_scroll.add_child(tower)

	_shaft = TowerShaft.new()
	_shaft.floor_opened.connect(_on_floor_opened)
	_shaft.stop_opened.connect(func(floor_id: int) -> void: _commute.stop_opened(_floors.get_children(), _residents, floor_id))
	tower.add_child(_shaft)

	_floors = VBoxContainer.new()
	_floors.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Floors touch, so the room borders read as floor slabs.
	_floors.add_theme_constant_override("separation", 0)
	tower.add_child(_floors)

	# The sidebar scrolls, so every action stays reachable on a short window. 312 is 300 plus the scrollbar.
	var sidebar_scroll := ScrollContainer.new()
	sidebar_scroll.custom_minimum_size = Vector2(312, 0)
	sidebar_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sidebar_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(sidebar_scroll)
	var sidebar := VBoxContainer.new()
	sidebar.add_theme_constant_override("separation", 4)
	sidebar_scroll.add_child(sidebar)

	var pause := _make_button("Pause  [%s]" % _bindings.hint(&"ui_cancel"), "pause_button",
		func(): _menus.open_pause(_pause_button))
	_pause_button = pause
	var end_day := _make_button("End day  [%s]" % _bindings.hint(&"end_day"), "end_day_button",
		func(): _core.EndDay())
	var build := _make_button("Build home  [%s]" % _bindings.hint(&"place_home"), "place_home_button",
		func(): _show_result("Build home", _core.PlaceFloor("home"), &"build"))
	var park := _make_button("Build park", "place_park_button",
		func(): _show_result("Build park", _core.PlaceFloor("park"), &"build"))
	var office := _make_button("Build office", "place_office_button",
		func(): _show_result("Build office", _core.PlaceFloor("office"), &"build"))
	var cafe := _make_button("Build cafe", "place_cafe_button",
		func(): _show_result("Build cafe", _core.PlaceFloor("cafe"), &"build"))
	var upgrade := _make_button("Upgrade elevator speed  [%s]" % _bindings.hint(&"upgrade_elevator"),
		"upgrade_elevator_button", func(): _show_result("Upgrade elevator speed", _core.UpgradeElevator()))
	_levers = SidebarLevers.new(_core, _show_result, _refresh)
	var levers := _levers.make_buttons(_make_button)
	var restock := _make_button("Restock shop", "restock_shop_button", _on_restock_pressed)
	# The hive chooses an office with an open post and the resident to fill it; the command checks the rest.
	var staff := _make_button("Staff office", "staff_office_button", func(): _show_result("Staff office", _core.StaffOffice()))

	var controls: Array[Button] = [pause, end_day, build, park, office, cafe, upgrade]
	controls.append_array(levers)
	controls.append_array([restock, staff])
	_hint_buttons = {
		&"pause": pause,
		&"end_day": end_day,
		&"place_home": build,
		&"upgrade_elevator": upgrade,
		&"open_settings": _settings_button,
	}
	var rows: Array = [[_settings_button]]
	for b in controls:
		sidebar.add_child(ActionRow.wrap(b))
		rows.append([b])
	FocusGrid.link_rows(rows)
	# After wrapping, so the build button's row exists to carry the selected kind's price.
	_levers.label_kinds()
	_message = StatusLine.new()
	column.add_child(_message)

	_menus = MenuController.new(_core, _sfx, _open_settings, _open_remap, save_path, _ui_options)
	_menus.new_game_requested.connect(_start_new_game)
	_menus.game_loaded.connect(_on_game_loaded)
	_menus.main_menu_visibility_changed.connect(_on_main_menu_visibility)
	add_child(_menus)

	_animation = AnimationSpeed.new()
	_animation.load_settings(settings_path)
	_animation.changed.connect(func() -> void: _shaft.set_time_scale(_animation.time_scale()))
	_shaft.set_time_scale(_animation.time_scale())
	_settings = SettingsLayer.new(_sfx, _window_state, _bindings, _animation, _ui_options)
	_settings.remap_requested.connect(_open_remap)
	_settings.closed.connect(_on_modal_closed)
	add_child(_settings)

	_remap = RemapLayer.new(_sfx, _bindings)
	_remap.closed.connect(_on_modal_closed)
	add_child(_remap)

	if DebugOverlay.enabled():
		_debug = DebugOverlay.new(_core)
		add_child(_debug)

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
	b.custom_minimum_size = Vector2(0, 40)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(_sfx.play.bind(&"ui_accept"))
	b.pressed.connect(on_press)
	_buttons.append(b)
	return b


func _open_settings(return_focus: Control = null) -> void:
	_menus.suspend_open_menu()
	_settings.open(return_focus if is_instance_valid(return_focus) else _settings_button)


## The Controls screen replaces the Settings panel. Closing it returns focus to the panel that opened Settings.
func _open_remap(explicit_opener: Control = null) -> void:
	var opener := explicit_opener if is_instance_valid(explicit_opener) else _settings.return_focus()
	_settings.close()
	_menus.suspend_open_menu()
	_remap.open(opener if is_instance_valid(opener) else _settings_button)


func _start_new_game() -> void:
	_last_floor_count = -1
	_budget.clear()
	_core.NewGame(SEED)
	_refresh(_core.Snapshot())
	_default_focus.grab_focus()


func _on_game_loaded() -> void:
	_budget.clear()
	_refresh(_core.Snapshot())
	_default_focus.grab_focus()


func _on_main_menu_visibility(open: bool) -> void:
	_game_column.visible = not open


func _on_modal_closed() -> void:
	_menus.resume_open_menu()
	_refresh_hints()


## Keeps the header's shortcut hints current after a rebind or a reset.
func _refresh_hints() -> void:
	if _bindings == null or _hint_buttons.is_empty():
		return
	_hint_buttons[&"pause"].text = "Pause  [%s]" % _bindings.hint(&"ui_cancel")
	_hint_buttons[&"end_day"].text = "End day  [%s]" % _bindings.hint(&"end_day")
	_hint_buttons[&"place_home"].text = "Build home  [%s]" % _bindings.hint(&"place_home")
	_hint_buttons[&"upgrade_elevator"].text = "Upgrade elevator speed  [%s]" % _bindings.hint(&"upgrade_elevator")
	_hint_buttons[&"open_settings"].text = "Settings  [%s]" % _bindings.hint(&"open_settings")


func _on_day_resolved(payload: Dictionary) -> void:
	var report: Dictionary = payload["report"]
	# The last command's feedback belongs to the day it was issued; replace it with the day's summary.
	_message.show_message(DaySummary.format(report, int(payload["snapshot"]["day"])))
	_budget.show_day(report)
	_sfx.play(&"day_end")
	if int(report["income"]) > 0:
		_sfx.play(&"coin")
	print("[Tallyhold] day resolved: day=%d trips=%d arrivals=%d income=%d" % [
		payload["day"], report["elevator_trips"], report["arrivals"], report["income"]])
	_refresh(payload["snapshot"])
	_start_shaft_day(int(report["elevator_trips"]))


## The car dings as its doors start opening at a floor. The lobby does not ding.
func _on_floor_opened() -> void:
	_sfx.play(&"elevator_ding")


## Refreshing rebuilds the floor rows. Let the containers lay them out before reading their tops, so the car's
## stops line up with the actual row heights (a park row is taller than a home row).
func _start_shaft_day(trips: int) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_inside_tree():
		return
	var plan := Commute.stop_plan(_floors.get_children(), _residents)
	_commute.start_day()
	_shaft.run_day(trips, plan["stops"], plan["floor_ids"])


func _refresh(snapshot: Dictionary) -> void:
	_header.show_snapshot(snapshot)
	_demand.show_snapshot(snapshot)
	_shaft.set_speed(int(snapshot["elevator_speed"]))
	ActionRow.show_costs(snapshot)
	_levers.show(snapshot)
	_residents = snapshot.get("residents", [])
	var previous: Control = get_viewport().gui_get_focus_owner()
	var previous_scroll := _tower_scroll.scroll_vertical
	# Detach before freeing, so the old panels are gone from the tree at once.
	for child in _floors.get_children():
		_floors.remove_child(child)
		child.queue_free()

	var floors: Array = snapshot.get("floors", [])
	var floors_changed := floors.size() != _last_floor_count
	_last_floor_count = floors.size()
	for i in range(floors.size() - 1, -1, -1):
		var floor_data: Variant = floors[i]
		if typeof(floor_data) != TYPE_DICTIONARY:
			continue
		var panel := FloorPanel.build(floor_data, snapshot.get("residents", []))
		panel.custom_minimum_size.y = 144
		_floors.add_child(panel)

	# The lobby sits under floor 1 at the bottom of the tower.
	_floors.add_child(LobbyRoom.new())


	# A new floor lands above the old ones, so reveal the top. A rebuild for the same tower keeps its place.
	_tower_scroll.scroll_vertical = 0 if floors_changed else previous_scroll
	_restore_focus(previous)
	if _debug != null:
		_debug.refresh()


## Focus must never fall to nothing after a rebuild: put it back on the same control, or on the default action.
func _restore_focus(previous: Control) -> void:
	if is_instance_valid(previous) and previous.is_inside_tree() and previous.focus_mode != Control.FOCUS_NONE:
		previous.grab_focus()
	else:
		_default_focus.grab_focus()


## Restocks the first shop that needs it (out of stock, else the lowest stock). The command checks the rest.
func _on_restock_pressed() -> void:
	var snapshot: Dictionary = _core.Snapshot()
	var target := FloorActions.pick(snapshot, "shop", true)
	if target.is_empty():
		_message.show_message("Restock shop: no shop to restock", "refused")
		return
	_show_result("Restock shop (floor %d)" % int(target["id"]), _core.RestockShop(int(target["id"])))


func _show_result(label: String, result: Dictionary, on_accept: StringName = &"") -> void:
	_message.show_message(ReasonText.message(label, result), "done" if result["accepted"] else "refused")
	if not result["accepted"]:
		_sfx.play(&"ui_error")
	else:
		# Commands change the snapshot (coins, floors, stock, speed); redraw so the view never shows stale state.
		_refresh(_core.Snapshot())
		if on_accept != &"":
			_sfx.play(on_accept)
