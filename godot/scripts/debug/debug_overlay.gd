class_name DebugOverlay
extends Control
## Debug-build diagnostics: a persistent DEBUG BUILD banner and a read-only panel toggled with F3 / R3.
## It reads SimCore.Diagnostics() and refreshes after each day and after each command. A release build does not
## create it, and the C# side compiles the diagnostics out when TALLYHOLD_DEBUG is not defined.

const TOGGLE_ACTION := &"toggle_debug"

var _core: Node
var _banner: Label
var _panel: PanelContainer
var _text: Label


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
	_panel.offset_top = 28.0
	_panel.offset_bottom = -12.0
	_panel.visible = false
	add_child(_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_bottom", 8)
	_panel.add_child(margin)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(scroll)

	_text = Label.new()
	_text.name = "debug_text_label"
	_text.autowrap_mode = TextServer.AUTOWRAP_OFF
	_text.add_theme_font_size_override("font_size", 12)
	_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_text)


func _ready() -> void:
	_core.DayResolved.connect(_on_day_resolved)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(TOGGLE_ACTION):
		toggle()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	_panel.visible = not _panel.visible
	if _panel.visible:
		refresh()


## Rebuilds the read-only text from SimCore.Diagnostics(). The banner stays up while the panel is closed.
func refresh() -> void:
	if _panel.visible:
		_text.text = _format(_core.Diagnostics())


func _on_day_resolved(_payload: Dictionary) -> void:
	refresh()


func _format(data: Dictionary) -> String:
	var lines: Array[String] = []
	lines.append("TALLYHOLD DIAGNOSTICS  schema %d" % int(data.get("schema_version", 0)))
	lines.append("Day %d  hash %s" % [int(data.get("day", 0)), String(data.get("state_hash", ""))])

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
	for entry in data.get("day_hashes", []):
		var day_hash: Dictionary = entry
		lines.append("  day %d  %s" % [int(day_hash.get("day", 0)), String(day_hash.get("hash", ""))])

	lines.append("Rule firings and events")
	for entry in data.get("days", []):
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
