class_name WindowState
extends Node
## Restores the window size, maximized state, fullscreen mode and integer scaling from the shared user settings
## file, and writes them on close, after a resize settles, or shortly after a Display change. The last windowed
## size is remembered while maximized or fullscreen, so the restored size is never the immersive dimensions.
## A display reset returns to the base size in windowed, fractional mode. Saving keeps the other sections, such
## as sound, and saving sound keeps this one.

signal saved

const SECTION := "window"
const MIN_WINDOW_SIZE := Vector2i(64, 64)
const SAVE_DELAY := 0.75
const MODE_SAVE_DELAY := 0.5

var _path := ""
var _last_windowed := Vector2i.ZERO
var _last_mode := Window.MODE_WINDOWED
var _settle: Timer
var _save_settle: Timer
var _mode_settle: Timer
var _pending_reset := false


func _init(path: String) -> void:
	_path = path
	name = "window_state"
	_settle = Timer.new()
	_settle.one_shot = true
	_settle.wait_time = 0.25
	_settle.timeout.connect(_commit_windowed_size)
	add_child(_settle)
	_save_settle = Timer.new()
	_save_settle.one_shot = true
	_save_settle.wait_time = SAVE_DELAY
	_save_settle.timeout.connect(save)
	add_child(_save_settle)
	_mode_settle = Timer.new()
	_mode_settle.one_shot = true
	_mode_settle.wait_time = MODE_SAVE_DELAY
	_mode_settle.timeout.connect(_save_settled_mode)
	add_child(_mode_settle)


func _ready() -> void:
	var state := load_state(_path)
	_last_windowed = state["size"]
	var window := get_window()
	apply_integer_scaling(window, bool(state["integer_scaling"]))
	if _last_windowed != Vector2i.ZERO:
		window.size = _last_windowed
	if bool(state["fullscreen"]):
		window.mode = Window.MODE_FULLSCREEN
	elif bool(state["maximized"]):
		window.mode = Window.MODE_MAXIMIZED
	window.size_changed.connect(_start_size_settle)
	window.close_requested.connect(save)
	_last_mode = window.mode


## Writes the state once a Display change has had time to finish, without waiting for the window to close.
func request_save() -> void:
	_save_settle.start()


## Switches between windowed and fullscreen and saves once the mode settles.
func toggle_fullscreen() -> void:
	var fullscreen := not _is_fullscreen(get_window())
	get_window().mode = Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED
	request_save()


## Returns to a windowed, fractional-scale window at the base size, whatever the current mode, and saves it.
## Leaving fullscreen or maximizing is asynchronous, so the size is applied once the window mode settles.
func reset_display() -> void:
	var window := get_window()
	apply_integer_scaling(window, false)
	var base := base_size(window)
	_last_windowed = base
	if _is_immersive(window):
		_pending_reset = true
		window.mode = Window.MODE_WINDOWED
		_mode_settle.start()
		return
	window.size = base
	save()


## Maximizing through the OS window controls has no signal of its own, so save on the mode transition.
func _process(_delta: float) -> void:
	var mode := get_window().mode
	if mode == _last_mode:
		return
	var previous := _last_mode
	_last_mode = mode
	if mode == Window.MODE_MINIMIZED or previous == Window.MODE_MINIMIZED:
		return
	if mode == Window.MODE_MAXIMIZED:
		save()
	elif _is_fullscreen_mode(mode) or _is_fullscreen_mode(previous):
		_mode_settle.start()


## Fullscreen leaves the window size in flux during the transition, so save after it settles. A pending display
## reset applies its base size then, retrying while the window still reports an immersive mode.
func _save_settled_mode() -> void:
	var window := get_window()
	if window.mode == Window.MODE_MINIMIZED:
		return
	if _pending_reset:
		if _is_immersive(window):
			_mode_settle.start()
			return
		_pending_reset = false
		window.size = _last_windowed
	save()


## Writes the last windowed size, whether the window is maximized, whether it is fullscreen, and whether
## integer scaling is on.
func save() -> void:
	_save_settle.stop()
	_mode_settle.stop()
	var window := get_window()
	var maximized := window.mode == Window.MODE_MAXIMIZED
	var fullscreen := _is_fullscreen(window)
	var integer_scaling := window.content_scale_stretch == Window.CONTENT_SCALE_STRETCH_INTEGER
	if not maximized and not fullscreen:
		_last_windowed = window.size
	if save_state(_path, _last_windowed, maximized, fullscreen, integer_scaling):
		saved.emit()


## The resize that comes with maximizing or going fullscreen can arrive before the mode changes, so commit
## only after it settles.
func _start_size_settle() -> void:
	if not _is_immersive(get_window()):
		_settle.start()


func _commit_windowed_size() -> void:
	if not _is_immersive(get_window()):
		_last_windowed = get_window().size
		save()


func _is_immersive(window: Window) -> bool:
	return window.mode == Window.MODE_MAXIMIZED or _is_fullscreen(window)


func _is_fullscreen(window: Window) -> bool:
	return _is_fullscreen_mode(window.mode)


func _is_fullscreen_mode(mode: int) -> bool:
	return mode == Window.MODE_FULLSCREEN or mode == Window.MODE_EXCLUSIVE_FULLSCREEN


## The saved size, maximized state, fullscreen mode and integer scaling. A missing or unusable size is
## Vector2i.ZERO.
static func load_state(path: String) -> Dictionary:
	var state := {"size": Vector2i.ZERO, "maximized": false, "fullscreen": false, "integer_scaling": false}
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return state
	var width := int(config.get_value(SECTION, "width", 0))
	var height := int(config.get_value(SECTION, "height", 0))
	if width > 0 and height > 0:
		state["size"] = Vector2i(width, height)
	state["maximized"] = bool(config.get_value(SECTION, "maximized", false))
	state["fullscreen"] = bool(config.get_value(SECTION, "fullscreen", false))
	state["integer_scaling"] = bool(config.get_value(SECTION, "integer_scaling", false))
	return state


## The base viewport size, which is the window size a fresh launch opens at. Falls back to the project's
## viewport size when content scaling is not configured.
static func base_size(window: Window) -> Vector2i:
	var base := window.content_scale_size
	if base.x > 0 and base.y > 0:
		return Vector2i(base)
	return Vector2i(
		int(ProjectSettings.get_setting("display/window/size/viewport_width", 1280)),
		int(ProjectSettings.get_setting("display/window/size/viewport_height", 720)))


## Switches between crisp integer scaling and fractional scaling. Integer scaling clips below the base viewport,
## so the window minimum becomes the base size while it is on.
static func apply_integer_scaling(window: Window, integer_scaling: bool) -> void:
	window.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER if integer_scaling \
		else Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	var base := window.content_scale_size
	window.min_size = base if integer_scaling and base.x > 0 and base.y > 0 else MIN_WINDOW_SIZE


## Saves the maximized, fullscreen and integer-scaling flags and, when size is positive, the windowed size.
## A zero size keeps the saved size, so closing while maximized or fullscreen does not replace the last
## windowed size. Returns false when the file cannot be written.
static func save_state(path: String, size: Vector2i, maximized: bool, fullscreen: bool,
		integer_scaling: bool) -> bool:
	var config := ConfigFile.new()
	config.load(path)
	if size.x > 0 and size.y > 0:
		config.set_value(SECTION, "width", size.x)
		config.set_value(SECTION, "height", size.y)
	config.set_value(SECTION, "maximized", maximized and not fullscreen)
	config.set_value(SECTION, "fullscreen", fullscreen)
	config.set_value(SECTION, "integer_scaling", integer_scaling)
	var error := config.save(path)
	if error != OK:
		push_warning("WindowState: cannot save settings to %s" % path)
		return false
	return true
