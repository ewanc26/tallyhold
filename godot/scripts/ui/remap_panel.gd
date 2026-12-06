class_name RemapPanel
extends PanelContainer
## The Controls screen. Each action lists its keyboard and gamepad bindings as buttons; pressing one listens for
## the next input, rejects a duplicate, and saves the change at once. The layer owns visibility; this panel owns
## its focus loop and returns focus to the opener when it closes.

signal closed

const ACTIONS := [
	"ui_accept", "ui_cancel", "ui_left", "ui_right", "ui_up", "ui_down",
	"end_day", "place_home", "upgrade_elevator", "open_settings", "toggle_fullscreen",
]
const ACTION_LABELS := {
	"ui_accept": "Accept / press",
	"ui_cancel": "Cancel / back",
	"ui_left": "Move left",
	"ui_right": "Move right",
	"ui_up": "Move up",
	"ui_down": "Move down",
	"end_day": "End day",
	"place_home": "Build home",
	"upgrade_elevator": "Upgrade elevator",
	"open_settings": "Open settings",
	"toggle_fullscreen": "Toggle fullscreen",
	"toggle_debug": "Toggle debug",
}

var _sfx: SfxPlayer
var _bindings: InputBindings
var _grid: GridContainer
var _status: Label
var _reset_controls: Button
var _close: Button
var _return_focus: Control
var _rows: Array = []
var _chips: Array = []
var _first_chip: Button
var _listening := false
var _listen_action := ""
var _listen_device := ""
var _listen_slot := -1
var _listen_button: Button
var _listen_previous_text := ""


func _init(sfx: SfxPlayer, bindings: InputBindings) -> void:
	_sfx = sfx
	_bindings = bindings
	custom_minimum_size = Vector2(680, 0)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	margin.add_child(box)

	var title := Label.new()
	title.text = "Controls"
	title.add_theme_font_size_override("font_size", 22)
	box.add_child(title)

	var hint := Label.new()
	hint.text = "Select a binding, then press a key or button. Escape cancels."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_color_override("font_color", Color(0.64, 0.663, 0.71, 1))
	box.add_child(hint)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 412)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)

	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 4)
	scroll.add_child(_grid)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	box.add_child(actions)
	_reset_controls = _make_action_button("Reset controls", "reset_controls_button", _reset_bindings)
	_close = _make_action_button("Close", "controls_close_button", close)
	actions.add_child(_reset_controls)
	actions.add_child(_close)

	_status = Label.new()
	_status.name = "controls_status_label"
	_status.custom_minimum_size = Vector2(0, 20)
	_status.add_theme_color_override("font_color", Color(0.64, 0.663, 0.71, 1))
	box.add_child(_status)

	_build_rows()
	_link_focus()


## Shows the Controls screen and focuses its first binding. The layer has already made itself visible.
func open(return_focus: Control) -> void:
	_return_focus = return_focus
	_cancel_listening()
	_status.text = ""
	_refresh_binding_texts()
	if is_instance_valid(_first_chip):
		_first_chip.grab_focus()


func close() -> void:
	_cancel_listening()
	closed.emit()
	if is_instance_valid(_return_focus):
		_return_focus.grab_focus()


func _build_rows() -> void:
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	_rows.clear()
	_chips.clear()
	_first_chip = null

	_grid.add_child(_header_label("Action"))
	_grid.add_child(_header_label("Keyboard"))
	_grid.add_child(_header_label("Gamepad"))

	for action in _action_ids():
		var action_label := Label.new()
		action_label.text = str(ACTION_LABELS.get(action, action))
		action_label.custom_minimum_size = Vector2(150, 0)
		action_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_grid.add_child(action_label)

		var row: Array = []
		for device in InputBindings.DEVICES:
			var cell := HBoxContainer.new()
			cell.add_theme_constant_override("separation", 4)
			_grid.add_child(cell)
			var names := _bindings.binding(action, device)
			for slot in names.size():
				var chip := _make_chip(action, device, slot, names[slot])
				cell.add_child(chip)
				row.append(chip)
				_chips.append({"action": action, "device": device, "slot": slot, "button": chip})
				if _first_chip == null:
					_first_chip = chip
		_rows.append(row)


## The debug toggle is listed only in builds that have the diagnostics overlay.
func _action_ids() -> Array[String]:
	var actions: Array[String] = []
	for action in ACTIONS:
		actions.append(String(action))
	if DebugOverlay.enabled():
		actions.append("toggle_debug")
	return actions


func _link_focus() -> void:
	var rows := _rows.duplicate()
	rows.append([_reset_controls, _close])
	FocusGrid.link_rows(rows)


func _header_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", Color(0.64, 0.663, 0.71, 1))
	return label


func _make_chip(action: String, device: String, slot: int, binding_name: String) -> Button:
	var chip := Button.new()
	chip.name = "remap_%s_%s_%d" % [action, device, slot]
	chip.text = InputEventParser.label_for(binding_name)
	chip.custom_minimum_size = Vector2(96, 28)
	chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chip.focus_mode = Control.FOCUS_ALL
	chip.pressed.connect(_on_chip_pressed.bind(action, device, slot, chip))
	chip.focus_entered.connect(_sfx.play.bind(&"ui_move"))
	return chip


func _make_action_button(text: String, node_name: String, on_press: Callable) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.custom_minimum_size = Vector2(0, 36)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(_sfx.play.bind(&"ui_accept"))
	button.pressed.connect(on_press)
	button.focus_entered.connect(_sfx.play.bind(&"ui_move"))
	return button


func _on_chip_pressed(action: String, device: String, slot: int, button: Button) -> void:
	if _listening and _listen_button == button:
		return
	_cancel_listening()
	_listening = true
	_listen_action = action
	_listen_device = device
	_listen_slot = slot
	_listen_button = button
	_listen_previous_text = button.text
	button.text = "Press a key..." if device == "keyboard" else "Press a button..."
	button.grab_focus()
	_status.text = "Listening for a %s. Escape cancels." % ("key" if device == "keyboard" else "button")
	_sfx.play(&"ui_accept")


## Capture happens before the GUI so a bindable key or button never also moves focus or presses a control.
func _input(event: InputEvent) -> void:
	if not _listening:
		return
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion):
		return
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and (key.physical_keycode == KEY_ESCAPE or key.keycode == KEY_ESCAPE):
			_cancel_listening()
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("ui_cancel"):
		_cancel_listening()
		get_viewport().set_input_as_handled()
		return
	var device := "keyboard" if event is InputEventKey else "gamepad"
	if device != _listen_device or not _is_bindable(event):
		get_viewport().set_input_as_handled()
		return

	var result := _bindings.rebind(_listen_action, _listen_device, _listen_slot, event)
	if bool(result["accepted"]):
		var label := InputEventParser.label_for(String(result["binding"]))
		_listen_button.text = label
		_status.text = "Bound to %s." % label
		_sfx.play(&"ui_accept")
		_stop_listening()
	else:
		_show_rejection(result)
		_sfx.play(&"ui_error")
		_cancel_listening()
	get_viewport().set_input_as_handled()


func _is_bindable(event: InputEvent) -> bool:
	if event is InputEventKey:
		var key := event as InputEventKey
		return key.pressed and not key.echo
	if event is InputEventJoypadButton:
		return (event as InputEventJoypadButton).pressed
	if event is InputEventJoypadMotion:
		return absf((event as InputEventJoypadMotion).axis_value) >= 0.5
	return false


func _show_rejection(result: Dictionary) -> void:
	if String(result.get("reason", "")) == "conflict":
		var other := String(result.get("action", ""))
		_status.text = "Already bound to %s." % ACTION_LABELS.get(other, other)
	else:
		_status.text = "That input cannot be bound."


func _stop_listening() -> void:
	_listening = false
	_listen_action = ""
	_listen_device = ""
	_listen_slot = -1
	_listen_button = null


func _cancel_listening() -> void:
	if not _listening:
		return
	if is_instance_valid(_listen_button):
		_listen_button.text = _listen_previous_text
	_stop_listening()


func _refresh_binding_texts() -> void:
	for chip in _chips:
		var names := _bindings.binding(str(chip["action"]), str(chip["device"]))
		var slot := int(chip["slot"])
		var button := chip["button"] as Button
		button.text = InputEventParser.label_for(names[slot]) if slot < names.size() else "?"


func _reset_bindings() -> void:
	_cancel_listening()
	_bindings.reset()
	_build_rows()
	_link_focus()
	_status.text = "Controls reset to defaults."
	_reset_controls.grab_focus()
