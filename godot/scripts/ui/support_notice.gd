extends CanvasLayer

## An occasional, dismissible support card. Not a modal: the game keeps running, and it never appears in headless runs
## (smoke tests and CI). Rules are plain constants below; state lives in a ConfigFile under user://.
##
## Rules: nothing shows until two weeks after the first launch; at most once every 180 days; "Don't show again" is permanent.

const STATE_PATH := "user://support_notice.cfg"
const SECTION := "support"
const FIRST_LAUNCH_DELAY_MS := 14 * 24 * 60 * 60 * 1000
const SHOW_INTERVAL_MS := 180 * 24 * 60 * 60 * 1000

var _config := ConfigFile.new()
var _card: PanelContainer


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	layer = 15
	_config.load(STATE_PATH)  # a missing or damaged file just leaves the defaults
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
	_config.save(STATE_PATH)


func _build() -> void:
	_card = PanelContainer.new()
	_card.name = "SupportCard"
	_card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	add_child(_card)

	var column := VBoxContainer.new()
	_card.add_child(column)
	var text := Label.new()
	text.text = "Enjoying Tallyhold? It's free and open source. If you'd like to help keep it going, the links are in the README under Support."
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(340, 0)
	column.add_child(text)

	var row := HBoxContainer.new()
	column.add_child(row)
	var never := Button.new()
	never.text = "Don't show again"
	never.pressed.connect(func() -> void:
		_config.set_value(SECTION, "opt_out", true)
		_save()
		_card.hide())
	row.add_child(never)
	var dismiss := Button.new()
	dismiss.text = "Dismiss"
	dismiss.pressed.connect(func() -> void: _card.hide())
	row.add_child(dismiss)
