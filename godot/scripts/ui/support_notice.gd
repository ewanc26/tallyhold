extends CanvasLayer

## An occasional, dismissible support card. Not a modal: the game keeps running, and it never appears in headless runs
## (smoke tests and CI). Rules are plain constants below; state lives in a ConfigFile under user://.
##
## It takes focus when it appears, so a controller or keyboard player can use it. Cancel dismisses it and focus goes back
## where it was. If focus moves elsewhere (a click, another screen) it closes, so it is never left out of reach.
##
## Rules: nothing shows until two weeks after the first launch; at most once every 180 days; "Don't show again" is permanent.

const SECTION := "support"
const FIRST_LAUNCH_DELAY_MS := 14 * 24 * 60 * 60 * 1000
const SHOW_INTERVAL_MS := 180 * 24 * 60 * 60 * 1000

var state_path := "user://support_notice.cfg"

var _config := ConfigFile.new()
var _return_focus: Control
var _card: PanelContainer


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	layer = 15
	_config.load(state_path)  # a missing or damaged file just leaves the defaults
	var now := int(Time.get_unix_time_from_system() * 1000.0)
	if not _config.has_section_key(SECTION, "first_seen_ms"):
		_config.set_value(SECTION, "first_seen_ms", now)
	var first_seen := int(_config.get_value(SECTION, "first_seen_ms", now))
	var opted_out := bool(_config.get_value(SECTION, "opt_out", false))
	var last_shown := int(_config.get_value(SECTION, "last_shown_ms", -1))
	var due := now - first_seen >= FIRST_LAUNCH_DELAY_MS and (last_shown < 0 or now - last_shown >= SHOW_INTERVAL_MS)
	if due and not opted_out:
		_config.set_value(SECTION, "last_shown_ms", now)
		_build()
	_save()


func _save() -> void:
	_config.save(state_path)


func _build() -> void:
	_card = PanelContainer.new()
	_card.name = "SupportCard"
	_card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	# The card is still empty here, so it has to grow up and left from the corner as its contents arrive.
	_card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_card)

	var column := VBoxContainer.new()
	_card.add_child(column)
	var text := Label.new()
	text.text = "Enjoying Tallyhold? It's free and open source. If you'd like to help keep it going, the links are under Credits and support in the menu."
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(340, 0)
	UiText.track(text, UiText.DEFAULT_FONT_SIZE)
	column.add_child(text)

	var row := HBoxContainer.new()
	column.add_child(row)
	var never := Button.new()
	never.text = "Don't show again"
	never.pressed.connect(func() -> void:
		_config.set_value(SECTION, "opt_out", true)
		_save()
		_close())
	UiText.track(never, UiText.DEFAULT_FONT_SIZE)
	row.add_child(never)
	var dismiss := Button.new()
	dismiss.text = "Dismiss"
	dismiss.pressed.connect(_close)
	UiText.track(dismiss, UiText.DEFAULT_FONT_SIZE)
	row.add_child(dismiss)

	FocusGrid.link_rows([[never, dismiss]])
	# Deferred: the card is built before the main scene, whose menu takes focus as it opens.
	_take_focus.call_deferred(dismiss)


func _input(event: InputEvent) -> void:
	if _card != null and _card.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()


func _take_focus(button: Button) -> void:
	_return_focus = get_viewport().gui_get_focus_owner()
	button.grab_focus()
	get_viewport().gui_focus_changed.connect(_on_focus_changed)


func _on_focus_changed(control: Control) -> void:
	if not _card.is_ancestor_of(control):
		_close(false)


func _close(restore_focus := true) -> void:
	if get_viewport().gui_focus_changed.is_connected(_on_focus_changed):
		get_viewport().gui_focus_changed.disconnect(_on_focus_changed)
	_card.hide()
	if restore_focus and is_instance_valid(_return_focus) and _return_focus.is_visible_in_tree():
		_return_focus.grab_focus()
