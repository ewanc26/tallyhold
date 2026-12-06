class_name DebugOverlay
extends Control
## Debug-build diagnostics and save editing: a persistent DEBUG BUILD banner and a panel toggled with F3 / R3.
## It reads SimCore.Diagnostics() and refreshes after each day and after each command. The edit buttons apply the
## same typed patches as the CLI through SimCore.DebugSaveEdit(), to user://debug_edited_save.json. A release
## build does not create it, and the C# side compiles the diagnostics and editing out.

const TOGGLE_ACTION := &"toggle_debug"
const EDIT_SAVE := "user://debug_edited_save.json"
const DIAGNOSTICS_BASE_FONT := 12
const DIAGNOSTICS_MAX_FACTOR := 2.0

var _core: Node
var _banner: Label
var _panel: PanelContainer
var _text: Label
var _edit_status: Label
var _edit_coins: Button
var _previous_focus: Control
var _diagnostics_font := 0


## Editor runs and debug exports. A release export has neither marker.
static func enabled() -> bool:
	return OS.is_debug_build() or OS.has_feature("tallyhold_debug")


func _init(core: Node) -> void:
	_core = core
	name = "debug_overlay"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_banner = Label.new()
	_banner.name = "debug_banner_label"
	_banner.text = "DEBUG BUILD  -  F3 / R3 diagnostics"
	_banner.add_theme_color_override("font_color", Color(1, 0.82, 0.32, 1))
	_banner.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_banner.add_theme_constant_override("shadow_offset_x", 1)
	_banner.add_theme_constant_override("shadow_offset_y", 1)
	_banner.add_theme_font_size_override("font_size", 13)
	_banner.position = Vector2(8, 4)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_banner)

	_panel = PanelContainer.new()
	_panel.name = "debug_overlay_panel"
	_panel.anchor_left = 1.0
	_panel.anchor_right = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = -520.0
	_panel.offset_right = -12.0
	_panel.offset_top = 68.0
	_panel.offset_bottom = -12.0
	_panel.visible = false
	add_child(_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_bottom", 8)
	_panel.add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	margin.add_child(column)

	var edits := GridContainer.new()
	edits.name = "debug_edit_buttons"
	edits.columns = 2
	edits.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edits.add_theme_constant_override("h_separation", 6)
	edits.add_theme_constant_override("v_separation", 4)
	column.add_child(edits)
	_edit_coins = _add_edit_button(edits, "debug_edit_coins_button", "Coins +100", _on_edit_coins)
	_add_edit_button(edits, "debug_edit_satisfaction_button", "Satisfaction +10", _on_edit_satisfaction)
	_add_edit_button(edits, "debug_edit_stock_button", "Stock +10", _on_edit_stock)
	_add_edit_button(edits, "debug_edit_demand_button", "Demand +10", _on_edit_demand)
	_add_edit_button(edits, "debug_edit_elevator_button", "Elevator +1", _on_edit_elevator)

	_edit_status = Label.new()
	_edit_status.name = "debug_edit_status_label"
	_edit_status.text = "Edits write %s and tag it edited." % EDIT_SAVE
	_edit_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_edit_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_edit_status.custom_minimum_size.y = 28
	_edit_status.add_theme_font_size_override("font_size", 11)
	column.add_child(_edit_status)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)

	_text = Label.new()
	_text.name = "debug_text_label"
	# Wrapping keeps longer lines readable once the font grows in a small window.
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_font_size_override("font_size", DIAGNOSTICS_BASE_FONT)
	_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_text)


func _ready() -> void:
	_core.DayResolved.connect(_on_day_resolved)
	get_window().size_changed.connect(_update_diagnostics_font)
	_update_diagnostics_font()


## The whole interface scales with the window, so text below the base size shrinks with it. Grow the
## diagnostics font by the inverse of that scale, up to twice its base size, to keep it readable.
static func diagnostics_font_size(window_size: Vector2i, base_size: Vector2i) -> int:
	if base_size.x <= 0 or base_size.y <= 0:
		return DIAGNOSTICS_BASE_FONT
	var scale := minf(float(window_size.x) / float(base_size.x), float(window_size.y) / float(base_size.y))
	if scale <= 0.0:
		return DIAGNOSTICS_BASE_FONT
	return int(round(DIAGNOSTICS_BASE_FONT * clampf(1.0 / scale, 1.0, DIAGNOSTICS_MAX_FACTOR)))


func _update_diagnostics_font() -> void:
	var window := get_window()
	var size := diagnostics_font_size(window.size, window.content_scale_size)
	if size == _diagnostics_font:
		return
	_diagnostics_font = size
	_text.add_theme_font_size_override("font_size", size)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(TOGGLE_ACTION):
		toggle()
		get_viewport().set_input_as_handled()


## Opening the panel focuses the first edit button so the d-pad reaches the edits; closing restores focus.
func toggle() -> void:
	_panel.visible = not _panel.visible
	if _panel.visible:
		_previous_focus = get_viewport().gui_get_focus_owner()
		refresh()
		_edit_coins.grab_focus()
	elif is_instance_valid(_previous_focus):
		_previous_focus.grab_focus()


## Rebuilds the read-only text from SimCore.Diagnostics(). The banner stays up while the panel is closed.
func refresh() -> void:
	if _panel.visible:
		_text.text = _format(_core.Diagnostics())


func _on_day_resolved(_payload: Dictionary) -> void:
	refresh()


func _on_edit_coins() -> void:
	var data: Dictionary = _core.Diagnostics()
	_apply_edit({"schemaVersion": 1, "coins": int(data.get("coins", 0)) + 100})


func _on_edit_satisfaction() -> void:
	var residents: Array = _core.Diagnostics().get("residents", [])
	if residents.is_empty():
		_edit_status.text = "No residents to edit."
		return
	var resident: Dictionary = residents[0]
	_apply_edit({"schemaVersion": 1, "residents": [{
		"id": int(resident.get("id", 0)),
		"satisfaction": mini(100, int(resident.get("satisfaction", 0)) + 10),
	}]})


func _on_edit_stock() -> void:
	var shops: Array = _core.Diagnostics().get("shops", [])
	if shops.is_empty():
		_edit_status.text = "No shop to edit."
		return
	var shop: Dictionary = shops[0]
	_apply_edit({"schemaVersion": 1, "floors": [{
		"id": int(shop.get("id", 0)),
		"stock": mini(100, int(shop.get("stock", 0)) + 10),
	}]})


func _on_edit_demand() -> void:
	var shops: Array = _core.Diagnostics().get("shops", [])
	if shops.is_empty():
		_edit_status.text = "No shop to edit."
		return
	var shop: Dictionary = shops[0]
	_apply_edit({"schemaVersion": 1, "floors": [{
		"id": int(shop.get("id", 0)),
		"demand": mini(100, int(shop.get("demand", 0)) + 10),
	}]})


func _on_edit_elevator() -> void:
	var elevator: Dictionary = _core.Diagnostics().get("elevator", {})
	var speed := int(elevator.get("speed", 1))
	var max_speed := int(elevator.get("max_speed", speed))
	_apply_edit({"schemaVersion": 1, "elevatorSpeed": mini(max_speed, speed + 1)})


## Saves the live game first, so the patch starts from what is on screen, then reloads the edited state.
func _apply_edit(patch: Dictionary) -> void:
	var saved: Dictionary = _core.SaveGame(EDIT_SAVE)
	if not bool(saved.get("accepted", false)):
		_edit_status.text = "Cannot save for editing: %s" % saved.get("reason", "error")
		return
	var result: Dictionary = _core.DebugSaveEdit(JSON.stringify(patch), EDIT_SAVE)
	if not bool(result.get("accepted", false)):
		_edit_status.text = "Edit rejected: %s" % result.get("detail", result.get("reason", "error"))
		return
	var view := get_parent()
	if view != null and view.has_method("_refresh"):
		view.call("_refresh", _core.Snapshot())
	refresh()
	_edit_status.text = "Edited; the save is tagged edited."


func _add_edit_button(parent: Control, node_name: String, label: String, action: Callable) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = label
	button.add_theme_font_size_override("font_size", 11)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_ALL
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _format(data: Dictionary) -> String:
	var lines: Array[String] = []
	lines.append("TALLYHOLD DIAGNOSTICS  schema %d" % int(data.get("schema_version", 0)))
	lines.append("Day %d  hash %s" % [int(data.get("day", 0)), String(data.get("state_hash", ""))])
	if bool(data.get("edited", false)):
		lines.append("EDITED SAVE  -  written by the debug editor")

	var elevator: Dictionary = data.get("elevator", {})
	lines.append("Elevator  speed %d / %d  -  %d trips/day  -  %d residents" % [
		int(elevator.get("speed", 0)), int(elevator.get("max_speed", 0)),
		int(elevator.get("trips_per_day", 0)), int(elevator.get("residents", 0))])

	var residents: Array = data.get("residents", [])
	lines.append("Residents (%d)" % residents.size())
	for entry in residents:
		var resident: Dictionary = entry
		var job := int(resident.get("job_floor_id", -1))
		lines.append("  slot %d  id %d  home %d  job %s  satisfaction %d" % [
			int(resident.get("slot", 0)), int(resident.get("id", 0)),
			int(resident.get("home_floor_id", 0)), "-" if job < 0 else str(job),
			int(resident.get("satisfaction", 0))])

	var shops: Array = data.get("shops", [])
	lines.append("Shops (%d)" % shops.size())
	for entry in shops:
		var shop: Dictionary = entry
		lines.append("  floor %d  %s  stock %d  demand %d" % [
			int(shop.get("id", 0)), String(shop.get("kind", "")),
			int(shop.get("stock", 0)), int(shop.get("demand", 0))])

	var offices: Array = data.get("offices", [])
	lines.append("Offices (%d)" % offices.size())
	for entry in offices:
		var office: Dictionary = entry
		lines.append("  floor %d  %s  jobs %d / %d filled" % [
			int(office.get("id", 0)), String(office.get("kind", "")),
			int(office.get("filled", 0)), int(office.get("jobs", 0))])

	lines.append("Day hashes")
	var day_hashes: Array = data.get("day_hashes", [])
	if day_hashes.is_empty():
		lines.append("  none")
	for entry in day_hashes:
		var day_hash: Dictionary = entry
		lines.append("  day %d  %s" % [int(day_hash.get("day", 0)), String(day_hash.get("hash", ""))])

	lines.append("Rule firings and events")
	var days: Array = data.get("days", [])
	if days.is_empty():
		lines.append("  none")
	for entry in days:
		var day: Dictionary = entry
		for firing in day.get("rule_firings", []):
			lines.append("  %s" % String(firing))
		for event in day.get("events", []):
			var recorded: Dictionary = event
			lines.append("  day %d: %s" % [int(recorded.get("day", 0)), String(recorded.get("type", ""))])

	var hive: Dictionary = data.get("hive", {})
	lines.append("Hive hidden weights (%d)" % (hive.get("hidden_weights", []) as Array).size())
	lines.append_array(_weight_lines(hive.get("hidden_weights", [])))
	lines.append("Hive output weights (%d)" % (hive.get("output_weights", []) as Array).size())
	lines.append_array(_weight_lines(hive.get("output_weights", [])))
	lines.append("Hive shop weights (%d)" % (hive.get("shop_weights", []) as Array).size())
	lines.append_array(_weight_lines(hive.get("shop_weights", [])))
	lines.append("Hive job weights (%d)" % (hive.get("job_weights", []) as Array).size())
	lines.append_array(_weight_lines(hive.get("job_weights", [])))
	return "\n".join(lines)


## Eight weights per row keeps the fixed-point numbers readable in the narrow panel.
func _weight_lines(values: Array) -> Array[String]:
	var lines: Array[String] = []
	var row: Array[String] = []
	for value in values:
		row.append(str(int(value)))
		if row.size() == 8:
			lines.append("  " + " ".join(row))
			row = []
	if not row.is_empty():
		lines.append("  " + " ".join(row))
	return lines
