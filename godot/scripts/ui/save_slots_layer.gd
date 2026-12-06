class_name SaveSlotsLayer
extends Control
## The modal save-slot screen. It lists every slot with its day, coins and save date, and emits the chosen slot.
## Save mode offers every slot to overwrite; Load mode only offers slots with a save. It owns focus while open.

signal slot_chosen(index: int)
signal closed

const SAVE_MODE := "save"
const LOAD_MODE := "load"

var _slots: SaveSlots
var _sfx: SfxPlayer
var _mode := LOAD_MODE
var _title: Label
var _subtitle: Label
var _status: Label
var _buttons: Array[Button] = []
var _back: Button


func _init(sfx: SfxPlayer, slots: SaveSlots) -> void:
	_sfx = sfx
	_slots = slots
	name = "save_slots_layer"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel := PanelContainer.new()
	panel.name = "save_slots_panel"
	panel.custom_minimum_size = Vector2(520, 0)
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_bottom", 22)
	panel.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	margin.add_child(box)

	_title = Label.new()
	_title.name = "save_slots_title"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 30)
	box.add_child(_title)

	_subtitle = Label.new()
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.add_theme_color_override("font_color", Color(0.64, 0.663, 0.71, 1))
	_subtitle.add_theme_font_size_override("font_size", 13)
	box.add_child(_subtitle)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 6)
	box.add_child(spacer)

	for index in range(1, SaveSlots.SLOT_COUNT + 1):
		var button := Button.new()
		button.name = "save_slot_%d_button" % index
		button.custom_minimum_size = Vector2(0, 44)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.focus_entered.connect(_sfx.play.bind(&"ui_move"))
		button.pressed.connect(_sfx.play.bind(&"ui_accept"))
		button.pressed.connect(_choose.bind(index))
		box.add_child(button)
		_buttons.append(button)

	_back = Button.new()
	_back.name = "save_slots_back_button"
	_back.text = "Back"
	_back.custom_minimum_size = Vector2(0, 44)
	_back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_back.focus_entered.connect(_sfx.play.bind(&"ui_move"))
	_back.pressed.connect(_sfx.play.bind(&"ui_accept"))
	_back.pressed.connect(close)
	box.add_child(_back)

	_status = Label.new()
	_status.name = "save_slots_status_label"
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.custom_minimum_size = Vector2(0, 20)
	_status.add_theme_color_override("font_color", Color(0.64, 0.663, 0.71, 1))
	_status.add_theme_font_size_override("font_size", 13)
	box.add_child(_status)


func open(mode: String) -> void:
	_mode = mode
	var saving := mode == SAVE_MODE
	_title.text = "Save game" if saving else "Load game"
	_subtitle.text = "Choose a slot to overwrite." if saving else "Choose a saved tower."
	_status.text = ""
	visible = true
	_refresh()
	_grab_first()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func set_status(text: String) -> void:
	_status.text = text


func mode() -> String:
	return _mode


func slot_button(index: int) -> Button:
	if index < 1 or index > _buttons.size():
		return null
	return _buttons[index - 1]


func _choose(index: int) -> void:
	slot_chosen.emit(index)


## Labels come from the save files on every open, so a save made in this session shows at once.
func _refresh() -> void:
	for index in range(1, SaveSlots.SLOT_COUNT + 1):
		var button := slot_button(index)
		var summary := _slots.summary(index)
		button.text = _slot_text(summary)
		var offer := _mode == SAVE_MODE or _slots.has_save(index)
		button.disabled = not offer
		button.focus_mode = Control.FOCUS_ALL if offer else Control.FOCUS_NONE
	_relink()


func _slot_text(summary: Dictionary) -> String:
	var label := "Slot %d" % int(summary["slot"])
	if bool(summary["readable"]):
		var text := "%s  -  Day %d  -  %d coins" % [label, int(summary["day"]), int(summary["coins"])]
		if String(summary["saved_at"]) != "":
			text += "  -  %s" % summary["saved_at"]
		return text
	if bool(summary["exists"]):
		return "%s  -  Damaged save" % label
	if bool(summary["backup"]):
		return "%s  -  Backup save" % label
	return "%s  -  Empty" % label


func _grab_first() -> void:
	for button in _buttons + [_back]:
		if not button.disabled:
			button.grab_focus()
			return


## Disabled slots leave the focus loop, so the d-pad never lands on a slot that cannot be chosen.
func _relink() -> void:
	var rows: Array = []
	for button in _buttons + [_back]:
		if button.focus_mode != Control.FOCUS_NONE:
			rows.append([button])
	FocusGrid.link_rows(rows)
