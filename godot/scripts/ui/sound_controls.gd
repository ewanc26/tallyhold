class_name SoundControls
extends HBoxContainer
## A row of sound controls: mute, volume down, the current percentage, and volume up.
## Every button is focusable and changes the shared SfxPlayer; the chosen level applies to sounds already playing.

var _sfx: SfxPlayer
var _mute_button: Button
var _volume_down: Button
var _volume_up: Button
var _volume_label: Label
var _volume_step := SfxPlayer.VOLUME_STEPS.size() - 1


func _init(sfx: SfxPlayer) -> void:
	_sfx = sfx
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_theme_constant_override("separation", 6)

	_mute_button = _make_button("Mute", "mute_sound_button", _toggle_mute, 88)
	_volume_down = _make_button("Vol -", "volume_down_button", func(): _change_volume(-1), 56)

	_volume_label = Label.new()
	_volume_label.name = "volume_label"
	_volume_label.custom_minimum_size = Vector2(44, 0)
	_volume_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_volume_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_volume_label)

	_volume_up = _make_button("Vol +", "volume_up_button", func(): _change_volume(1), 56)
	_sfx.changed.connect(_sync_from_player)
	_sync_from_player()


## The three focusable controls, in the order the focus grid links them.
func controls() -> Array[Button]:
	return [_mute_button, _volume_down, _volume_up]


func _make_button(text: String, node_name: String, on_press: Callable, width: float) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.custom_minimum_size = Vector2(width, 32)
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(_sfx.play.bind(&"ui_accept"))
	button.pressed.connect(on_press)
	button.focus_entered.connect(_sfx.play.bind(&"ui_move"))
	add_child(button)
	return button


func _toggle_mute() -> void:
	var muted := not _sfx.is_muted()
	_sfx.set_muted(muted)
	_mute_button.text = "Unmute" if muted else "Mute"


func _change_volume(delta: int) -> void:
	_volume_step = clampi(_volume_step + delta, 0, SfxPlayer.VOLUME_STEPS.size() - 1)
	_sfx.set_volume_percent(int(SfxPlayer.VOLUME_STEPS[_volume_step]))
	_volume_label.text = "%d%%" % _sfx.volume_percent()


## Shows the player's current state, in case something else changed it before the controls were built.
func _sync_from_player() -> void:
	_volume_step = SfxPlayer.VOLUME_STEPS.find(_sfx.volume_percent())
	if _volume_step < 0:
		_volume_step = SfxPlayer.VOLUME_STEPS.size() - 1
	_volume_label.text = "%d%%" % _sfx.volume_percent()
	_mute_button.text = "Unmute" if _sfx.is_muted() else "Mute"
