class_name SettingsPanel
extends PanelContainer
## The settings panel content. SettingsLayer owns visibility; this panel owns its focus loop and returns focus
## to the opener when it closes.

signal closed
signal remap_requested

var _sfx: SfxPlayer
var _window_state: WindowState
var _bindings: InputBindings
var _sound: SoundControls
var _reset: Button
var _fullscreen: Button
var _integer: Button
var _display_reset: Button
var _remap_controls: Button
var _slow: Button
var _hold: Button
var _text_size: Button
var _animation: AnimationSpeed
var _options: UiOptions
var _close: Button
var _saved: Label
var _saved_timer: Timer
var _return_focus: Control
var _scroll: ScrollContainer
var _margin: MarginContainer
## Room kept clear above and below the panel, so it never runs off the window.
const WINDOW_CLEARANCE := 40.0


func _init(sfx: SfxPlayer, window_state: WindowState, bindings: InputBindings, animation: AnimationSpeed,
		options: UiOptions) -> void:
	_sfx = sfx
	_animation = animation
	_options = options
	_window_state = window_state
	_bindings = bindings
	_window_state.saved.connect(_on_saved)
	_saved_timer = Timer.new()
	_saved_timer.one_shot = true
	_saved_timer.wait_time = 1.5
	_saved_timer.timeout.connect(_clear_saved)
	add_child(_saved_timer)
	custom_minimum_size = Vector2(360, 0)

	# At large text sizes the content is taller than the window, so the panel scrolls rather than running off it.
	_scroll = ScrollContainer.new()
	_scroll.name = "settings_scroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)

	_margin = MarginContainer.new()
	_margin.add_theme_constant_override("margin_left", 20)
	_margin.add_theme_constant_override("margin_top", 20)
	_margin.add_theme_constant_override("margin_right", 20)
	_margin.add_theme_constant_override("margin_bottom", 20)
	_margin.minimum_size_changed.connect(_fit_height)
	_scroll.add_child(_margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_margin.add_child(box)

	var title := Label.new()
	title.text = "Settings"
	UiText.track(title, 22)
	box.add_child(title)

	var section := Label.new()
	section.text = "Sound effects"
	section.add_theme_color_override("font_color", Color(0.64, 0.663, 0.71, 1))
	box.add_child(section)

	_sound = SoundControls.new(sfx)
	_sound.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(_sound)

	_reset = Button.new()
	_reset.name = "settings_reset_button"
	_reset.text = "Reset to defaults"
	_reset.custom_minimum_size = Vector2(0, 36)
	_reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reset.pressed.connect(_sfx.play.bind(&"ui_accept"))
	_reset.pressed.connect(_sfx.reset_to_defaults)
	_reset.focus_entered.connect(_sfx.play.bind(&"ui_move"))
	box.add_child(_reset)

	var display_row := HBoxContainer.new()
	box.add_child(display_row)

	var display := Label.new()
	display.text = "Display"
	display.add_theme_color_override("font_color", Color(0.64, 0.663, 0.71, 1))
	display_row.add_child(display)

	var display_spacer := Control.new()
	display_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	display_row.add_child(display_spacer)

	_saved = Label.new()
	_saved.name = "settings_saved_label"
	_saved.add_theme_color_override("font_color", Color(0.58, 0.8, 0.58, 1))
	display_row.add_child(_saved)

	_fullscreen = Button.new()
	_fullscreen.name = "fullscreen_toggle"
	_fullscreen.text = "Fullscreen: Off"
	_fullscreen.custom_minimum_size = Vector2(0, 36)
	_fullscreen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fullscreen.pressed.connect(_sfx.play.bind(&"ui_accept"))
	_fullscreen.pressed.connect(_toggle_fullscreen)
	_fullscreen.focus_entered.connect(_sfx.play.bind(&"ui_move"))
	box.add_child(_fullscreen)

	_integer = Button.new()
	_integer.name = "integer_scaling_toggle"
	_integer.text = "Integer scaling: Off"
	_integer.custom_minimum_size = Vector2(0, 36)
	_integer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_integer.pressed.connect(_sfx.play.bind(&"ui_accept"))
	_integer.pressed.connect(_toggle_integer_scaling)
	_integer.focus_entered.connect(_sfx.play.bind(&"ui_move"))
	box.add_child(_integer)

	_display_reset = Button.new()
	_display_reset.name = "reset_display_button"
	_display_reset.text = "Reset display"
	_display_reset.custom_minimum_size = Vector2(0, 36)
	_display_reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_display_reset.pressed.connect(_sfx.play.bind(&"ui_accept"))
	_display_reset.pressed.connect(_reset_display)
	_display_reset.focus_entered.connect(_sfx.play.bind(&"ui_move"))
	box.add_child(_display_reset)

	var game := Label.new()
	game.text = "Game"
	game.add_theme_color_override("font_color", Color(0.64, 0.663, 0.71, 1))
	box.add_child(game)

	_slow = Button.new()
	_slow.name = "slow_animations_toggle"
	_slow.custom_minimum_size = Vector2(0, 36)
	_slow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slow.pressed.connect(_sfx.play.bind(&"ui_accept"))
	_slow.pressed.connect(_toggle_slow)
	_slow.focus_entered.connect(_sfx.play.bind(&"ui_move"))
	box.add_child(_slow)

	_hold = Button.new()
	_hold.name = "hold_to_confirm_toggle"
	_hold.custom_minimum_size = Vector2(0, 36)
	_hold.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hold.pressed.connect(_sfx.play.bind(&"ui_accept"))
	_hold.pressed.connect(_toggle_hold)
	_hold.focus_entered.connect(_sfx.play.bind(&"ui_move"))
	box.add_child(_hold)

	_text_size = Button.new()
	_text_size.name = "text_size_toggle"
	_text_size.custom_minimum_size = Vector2(0, 36)
	_text_size.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text_size.pressed.connect(_sfx.play.bind(&"ui_accept"))
	_text_size.pressed.connect(_cycle_text_size)
	_text_size.focus_entered.connect(_sfx.play.bind(&"ui_move"))
	box.add_child(_text_size)

	var controls := Label.new()
	controls.text = "Controls"
	controls.add_theme_color_override("font_color", Color(0.64, 0.663, 0.71, 1))
	box.add_child(controls)

	_remap_controls = Button.new()
	_remap_controls.name = "remap_controls_button"
	_remap_controls.text = "Remap controls"
	_remap_controls.custom_minimum_size = Vector2(0, 36)
	_remap_controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_remap_controls.pressed.connect(_sfx.play.bind(&"ui_accept"))
	_remap_controls.pressed.connect(_request_remap)
	_remap_controls.focus_entered.connect(_sfx.play.bind(&"ui_move"))
	box.add_child(_remap_controls)

	_close = Button.new()
	_close.name = "settings_close_button"
	_close.text = "Close"
	_close.custom_minimum_size = Vector2(0, 36)
	_close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_close.pressed.connect(_sfx.play.bind(&"ui_accept"))
	_close.pressed.connect(close)
	_close.focus_entered.connect(_sfx.play.bind(&"ui_move"))
	box.add_child(_close)

	var sound_controls := _sound.controls()
	FocusGrid.link_rows([sound_controls, [_reset], [_fullscreen], [_integer], [_display_reset],
		[_slow], [_hold], [_text_size], [_remap_controls], [_close]])
	# The action rows each have one control, so every sound control leads down to Reset.
	for button in sound_controls:
		button.focus_neighbor_bottom = button.get_path_to(_reset)


## Shows the panel's first control. The layer has already made itself visible.

func _ready() -> void:
	get_viewport().size_changed.connect(_fit_height)
	_fit_height.call_deferred()


## Caps the panel at the window's height, less a clearance, and lets the content scroll past that.
func _fit_height() -> void:
	if _scroll == null or not is_inside_tree():
		return
	var room := get_viewport_rect().size.y - WINDOW_CLEARANCE
	_scroll.custom_minimum_size.y = minf(_margin.get_combined_minimum_size().y, room)


func open(return_focus: Control) -> void:
	_return_focus = return_focus
	_saved.text = ""
	_saved_timer.stop()
	sync_display()
	_set_slow_text(_animation.is_slow())
	_set_hold_text(_options.holds_to_confirm())
	_set_text_size_text(_options.text_scale_percent())
	_sound.controls()[0].grab_focus()


## Re-reads the window mode and scaling, for a change made outside the panel's own controls.
func sync_display() -> void:
	_sync_fullscreen()
	_sync_integer_scaling()


func _toggle_fullscreen() -> void:
	_window_state.toggle_fullscreen()
	_sync_fullscreen()
	_fullscreen.grab_focus()


func _sync_fullscreen() -> void:
	_set_fullscreen_text(_is_fullscreen(get_window()))


func _set_fullscreen_text(fullscreen: bool) -> void:
	_fullscreen.text = "Fullscreen: %s  [%s]" % [
		"On" if fullscreen else "Off", _bindings.hint(&"toggle_fullscreen")]


func _is_fullscreen(window: Window) -> bool:
	return window.mode == Window.MODE_FULLSCREEN or window.mode == Window.MODE_EXCLUSIVE_FULLSCREEN


func _toggle_integer_scaling() -> void:
	var integer := get_window().content_scale_stretch != Window.CONTENT_SCALE_STRETCH_INTEGER
	WindowState.apply_integer_scaling(get_window(), integer)
	_set_integer_text(integer)
	_integer.grab_focus()
	_window_state.request_save()


func _sync_integer_scaling() -> void:
	_set_integer_text(get_window().content_scale_stretch == Window.CONTENT_SCALE_STRETCH_INTEGER)


func _set_integer_text(integer: bool) -> void:
	_integer.text = "Integer scaling: On" if integer else "Integer scaling: Off"


func _reset_display() -> void:
	_window_state.reset_display()
	sync_display()
	_display_reset.grab_focus()


func _toggle_slow() -> void:
	_animation.set_slow(not _animation.is_slow())
	_set_slow_text(_animation.is_slow())
	_slow.grab_focus()


func _toggle_hold() -> void:
	_options.set_hold_to_confirm(not _options.holds_to_confirm())
	_set_hold_text(_options.holds_to_confirm())
	_hold.grab_focus()


func _cycle_text_size() -> void:
	_options.set_text_scale_percent(_options.next_text_scale_percent())
	_set_text_size_text(_options.text_scale_percent())
	_text_size.grab_focus()


func _set_text_size_text(percent: int) -> void:
	_text_size.text = "Text size: %d%%" % percent


func _set_hold_text(hold: bool) -> void:
	_hold.text = "Hold to confirm: %s" % ("On" if hold else "Off")


func _set_slow_text(slow: bool) -> void:
	_slow.text = "Slow animations: %s" % ("On" if slow else "Off")


func _on_saved() -> void:
	sync_display()
	_saved.text = "Saved"
	_saved_timer.start()


func _clear_saved() -> void:
	_saved.text = ""


func _request_remap() -> void:
	remap_requested.emit()


func close() -> void:
	closed.emit()
	if is_instance_valid(_return_focus):
		_return_focus.grab_focus()


func return_focus() -> Control:
	return _return_focus
