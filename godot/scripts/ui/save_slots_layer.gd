class_name SaveSlotsLayer
extends Control
## The modal save-slot screen. It lists every slot with its day, coins and save date, and emits the chosen slot.
## Save mode offers every slot to overwrite, asking first when the slot already holds a save; Load mode only
## offers slots with a save. Delete a save asks for a slot and confirms before removing it. It owns focus while open.

signal slot_chosen(index: int)
signal closed

const SAVE_MODE := "save"
const LOAD_MODE := "load"

enum State { LIST, CONFIRM_OVERWRITE, DELETE_LIST, CONFIRM_DELETE }

var _slots: SaveSlots
var _sfx: SfxPlayer
var _mode := LOAD_MODE
var _state := State.LIST
var _pending := 0
var _title: Label
var _subtitle: Label
var _status: Label
var _list: VBoxContainer
var _confirm: VBoxContainer
var _confirm_text: Label
var _confirm_button: Button
var _hold_confirm: HoldToConfirm
var _active_confirm: Button
var _options: UiOptions
var _cancel_button: Button
var _buttons: Array[Button] = []
var _back: Button
var _delete_button: Button


func _init(sfx: SfxPlayer, slots: SaveSlots, options: UiOptions) -> void:
	_sfx = sfx
	_slots = slots
	_options = options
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

	_list = VBoxContainer.new()
	_list.name = "save_slots_list"
	_list.add_theme_constant_override("separation", 8)
	box.add_child(_list)

	for index in range(1, SaveSlots.SLOT_COUNT + 1):
		var button := _make_action("save_slot_%d_button" % index, "")
		button.pressed.connect(_choose.bind(index))
		_list.add_child(button)
		_buttons.append(button)

	_back = _make_action("save_slots_back_button", "Back")
	_back.pressed.connect(back)
	_list.add_child(_back)

	_delete_button = _make_action("save_slots_delete_button", "Delete a save")
	_delete_button.pressed.connect(_show_delete_list)
	_list.add_child(_delete_button)

	_confirm = VBoxContainer.new()
	_confirm.name = "save_slots_confirm"
	_confirm.add_theme_constant_override("separation", 8)
	_confirm.visible = false
	box.add_child(_confirm)

	_confirm_text = Label.new()
	_confirm_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_confirm_text.add_theme_color_override("font_color", Color(0.64, 0.663, 0.71, 1))
	_confirm_text.add_theme_font_size_override("font_size", 13)
	_confirm.add_child(_confirm_text)

	_confirm_button = _make_action("save_slots_confirm_button", "Overwrite")
	_confirm_button.pressed.connect(_on_confirmed)
	_confirm.add_child(_confirm_button)

	# The held version of the same confirmation, used only when hold to confirm is on.
	_hold_confirm = HoldToConfirm.new()
	_hold_confirm.name = "save_slots_hold_confirm_button"
	_hold_confirm.custom_minimum_size = Vector2(0, 44)
	_hold_confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hold_confirm.visible = false
	_hold_confirm.focus_entered.connect(_sfx.play.bind(&"ui_move"))
	_hold_confirm.confirmed.connect(_sfx.play.bind(&"ui_accept"))
	_hold_confirm.confirmed.connect(_on_confirmed)
	_confirm.add_child(_hold_confirm)
	_active_confirm = _confirm_button

	_cancel_button = _make_action("save_slots_cancel_button", "Cancel")
	_cancel_button.pressed.connect(_on_cancelled)
	_confirm.add_child(_cancel_button)

	_status = Label.new()
	_status.name = "save_slots_status_label"
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.custom_minimum_size = Vector2(0, 20)
	_status.add_theme_color_override("font_color", Color(0.64, 0.663, 0.71, 1))
	_status.add_theme_font_size_override("font_size", 13)
	box.add_child(_status)


func open(mode: String) -> void:
	_mode = mode
	_pending = 0
	_status.text = ""
	visible = true
	_show_list()


## Back leaves a confirmation or the delete list first, and closes the screen from the slot list.
func back() -> void:
	match _state:
		State.CONFIRM_OVERWRITE, State.CONFIRM_DELETE:
			cancel_confirmation()
		State.DELETE_LIST:
			_show_list()
			if not _delete_button.disabled:
				_delete_button.grab_focus()
		_:
			close()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func set_status(text: String) -> void:
	if _state != State.LIST:
		cancel_confirmation()
	_status.text = text


func mode() -> String:
	return _mode


func slot_button(index: int) -> Button:
	if index < 1 or index > _buttons.size():
		return null
	return _buttons[index - 1]


func _make_action(node_name: String, text: String) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.custom_minimum_size = Vector2(0, 44)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_entered.connect(_sfx.play.bind(&"ui_move"))
	button.pressed.connect(_sfx.play.bind(&"ui_accept"))
	return button


func _show_list() -> void:
	_state = State.LIST
	_pending = 0
	_list.visible = true
	_confirm.visible = false
	var saving := _mode == SAVE_MODE
	_title.text = "Save game" if saving else "Load game"
	_subtitle.text = "Choose a slot to overwrite." if saving else "Choose a saved tower."
	_delete_button.visible = true
	var any := _any_save()
	_delete_button.disabled = not any
	_delete_button.focus_mode = Control.FOCUS_ALL if any else Control.FOCUS_NONE
	_refresh_slots()
	_relink_list()
	_grab_first()


func _show_delete_list() -> void:
	if not _any_save():
		return
	_state = State.DELETE_LIST
	_pending = 0
	_list.visible = true
	_confirm.visible = false
	_delete_button.visible = false
	_title.text = "Delete a save"
	_subtitle.text = "Choose a slot to delete. This cannot be undone."
	_refresh_slots()
	_relink_list()
	_grab_first()


## Labels come from the save files on every open, so a save made in this session shows at once.
func _refresh_slots() -> void:
	for index in range(1, SaveSlots.SLOT_COUNT + 1):
		var button := slot_button(index)
		button.text = _slot_text(_slots.summary(index))
		var offer := _slots.has_save(index)
		if _state == State.LIST and _mode == SAVE_MODE:
			offer = true
		button.disabled = not offer
		button.focus_mode = Control.FOCUS_ALL if offer else Control.FOCUS_NONE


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


func _choose(index: int) -> void:
	match _state:
		State.LIST:
			if _mode == SAVE_MODE and _slots.has_save(index):
				_show_confirmation(index, false)
			else:
				slot_chosen.emit(index)
		State.DELETE_LIST:
			if _slots.has_save(index):
				_show_confirmation(index, true)


func _show_confirmation(index: int, deleting: bool) -> void:
	_pending = index
	_state = State.CONFIRM_DELETE if deleting else State.CONFIRM_OVERWRITE
	_list.visible = false
	_confirm.visible = true
	if deleting:
		_title.text = "Delete slot %d?" % index
		_subtitle.text = "This cannot be undone."
		_confirm_button.text = "Delete"
		_hold_confirm.prompt = "Delete"
	else:
		_title.text = "Overwrite slot %d?" % index
		_subtitle.text = "The current save becomes its backup."
		_confirm_button.text = "Overwrite"
		_hold_confirm.prompt = "Overwrite"
	_confirm_text.text = _slot_text(_slots.summary(index))
	_choose_confirm_button()
	_relink_confirm()
	# Cancel has focus, so a stray press cannot replace or delete a save.
	_cancel_button.grab_focus()


## Shows the held confirm when hold to confirm is on, and the plain confirm otherwise. Only one is ever visible.
func _choose_confirm_button() -> void:
	var held := _options.holds_to_confirm()
	_hold_confirm.visible = held
	_confirm_button.visible = not held
	_active_confirm = _hold_confirm if held else _confirm_button


func _on_confirmed() -> void:
	if _state == State.CONFIRM_DELETE:
		_delete_slot(_pending)
	else:
		slot_chosen.emit(_pending)


func _on_cancelled() -> void:
	cancel_confirmation()


## Returns to the list the prompt came from, with focus on the slot that was being confirmed.
func cancel_confirmation() -> void:
	var index := _pending
	if _state == State.CONFIRM_DELETE:
		_show_delete_list()
	else:
		_show_list()
	var button := slot_button(index)
	if button != null and not button.disabled:
		button.grab_focus()


func _delete_slot(index: int) -> void:
	if not _slots.remove(index):
		set_status("Delete failed.")
		_sfx.play(&"ui_error")
		return
	if _any_save():
		_show_delete_list()
	else:
		_show_list()
	_status.text = "Deleted slot %d." % index


func _any_save() -> bool:
	for index in range(1, SaveSlots.SLOT_COUNT + 1):
		if _slots.has_save(index):
			return true
	return false


func _grab_first() -> void:
	for button in _buttons + [_back, _delete_button]:
		if button.visible and not button.disabled:
			button.grab_focus()
			return


## Disabled or hidden actions leave the focus loop, so the d-pad never lands on one that cannot be pressed.
func _relink_list() -> void:
	var rows: Array = []
	for button in _buttons + [_back, _delete_button]:
		if button.visible and button.focus_mode != Control.FOCUS_NONE:
			rows.append([button])
	FocusGrid.link_rows(rows)


func _relink_confirm() -> void:
	FocusGrid.link_rows([[_active_confirm], [_cancel_button]])
