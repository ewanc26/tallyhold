class_name MenuLayer
extends Control
## A reusable modal menu: a backdrop, a framed panel, a column of actions and a status line.
## It owns focus while open and returns it to the opener on close.

signal action_requested(action: StringName)

const BACKDROP := "res://assets/ui/menu_backdrop.png"

var _sfx: SfxPlayer
var _panel: PanelContainer
var _status: Label
var _entries: Array = []
var _by_id: Dictionary = {}
var _return_focus: Control


func _init(sfx: SfxPlayer, node_id: String, title: String, subtitle: String, entries: Array,
		opaque: bool) -> void:
	_sfx = sfx
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	if opaque:
		var backdrop := TextureRect.new()
		backdrop.name = "menu_backdrop"
		backdrop.texture = load(BACKDROP)
		backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(backdrop)
	else:
		var dim := ColorRect.new()
		dim.color = Color(0, 0, 0, 0.62)
		dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_panel = PanelContainer.new()
	_panel.name = "menu_panel"
	_panel.custom_minimum_size = Vector2(380, 0)
	center.add_child(_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_bottom", 22)
	_panel.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	margin.add_child(box)

	var title_label := Label.new()
	title_label.text = title
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 30)
	box.add_child(title_label)

	var subtitle_label := Label.new()
	subtitle_label.text = subtitle
	subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_label.add_theme_color_override("font_color", Color(0.64, 0.663, 0.71, 1))
	subtitle_label.add_theme_font_size_override("font_size", 13)
	box.add_child(subtitle_label)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 6)
	box.add_child(spacer)

	for entry in entries:
		var button := Button.new()
		button.name = "%s_%s_button" % [node_id, String(entry["id"])]
		button.text = String(entry["label"])
		button.custom_minimum_size = Vector2(0, 44)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.focus_entered.connect(_sfx.play.bind(&"ui_move"))
		button.pressed.connect(_sfx.play.bind(&"ui_accept"))
		button.pressed.connect(_on_pressed.bind(StringName(entry["id"])))
		box.add_child(button)
		var item := {"id": StringName(entry["id"]), "button": button}
		_entries.append(item)
		_by_id[item["id"]] = button
		set_enabled(item["id"], not bool(entry.get("disabled", false)))

	_status = Label.new()
	_status.name = "%s_status_label" % node_id
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.custom_minimum_size = Vector2(0, 20)
	_status.add_theme_color_override("font_color", Color(0.64, 0.663, 0.71, 1))
	_status.add_theme_font_size_override("font_size", 13)
	box.add_child(_status)


## Shows the menu and focuses its first enabled action. The layer owns its visibility.
func open(return_focus: Control) -> void:
	_return_focus = return_focus
	_status.text = ""
	visible = true
	_panel.visible = true
	_relink()
	_grab_first()


## Hides the panel and its actions while another modal screen covers the menu. The backdrop stays, so the
## screen behind the modal does not change.
func set_content_visible(show: bool) -> void:
	_panel.visible = show
	if show and visible:
		_relink()
		_grab_first()


## Hides the menu and puts focus back where it came from.
func close() -> void:
	visible = false
	if is_instance_valid(_return_focus) and _return_focus.is_visible_in_tree():
		_return_focus.grab_focus()


func set_status(text: String) -> void:
	_status.text = text


func set_enabled(id: StringName, enabled: bool) -> void:
	var button := button(id)
	if button == null:
		return
	button.disabled = not enabled
	button.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
	_relink()


func button(id: StringName) -> Button:
	return _by_id.get(id) as Button


func _on_pressed(action: StringName) -> void:
	action_requested.emit(action)


func _grab_first() -> void:
	for entry in _entries:
		var button: Button = entry["button"]
		if not button.disabled:
			button.grab_focus()
			return


## Disabled actions leave the focus loop, so the d-pad never lands on a control it cannot press.
func _relink() -> void:
	var rows: Array = []
	for entry in _entries:
		var button: Button = entry["button"]
		if button.focus_mode != Control.FOCUS_NONE:
			rows.append([button])
	FocusGrid.link_rows(rows)
