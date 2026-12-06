class_name ClipPlayer
extends Control
## Plays one clip from assets/animations by stacking its strips as layers, back to front, in index order.
## Each layer shows the variation for this figure. With no cycle count a clip plays forever (loop clips) or once
## (once clips, which then hold their last frame). With a cycle count, a loop clip plays that many cycles and stops
## on its last frame. `finished` is emitted once, when the clip stops. Timing comes from the clip's frames and fps.

signal finished

const SCALE := 3

var _clip_id := ""
var _clip: Dictionary = {}
var _strips: Array = []
var _layers: Array[TextureRect] = []
var _variation := 0
var _cycles := 0
var _elapsed := 0.0
var _frame := -1
var _running := false
## Scales the time a clip advances each frame. 1.0 is normal; the car uses a slower value when the option is on.
var time_scale := 1.0


## Starts `clip_id` for this figure from the beginning. Safe to call while another clip is playing: the old clip stops.
func setup(clip: String, variation: int, cycles: int = 0) -> void:
	_clip_id = clip
	_clip = SpriteSheet.clip(clip)
	_variation = variation
	_cycles = cycles
	var width := int(_clip.get("frameWidth", 0)) * SCALE
	var height := int(_clip.get("frameHeight", 0)) * SCALE
	custom_minimum_size = Vector2(width, height)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for layer in _layers:
		layer.queue_free()
	_layers.clear()
	_strips = _clip.get("strips", [])
	for _strip in _strips:
		var layer := TextureRect.new()
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		layer.stretch_mode = TextureRect.STRETCH_SCALE
		layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(layer)
		_layers.append(layer)
	_elapsed = 0.0
	_running = not _clip.is_empty()
	_show(0)
	set_process(_running)


func clip_id() -> String:
	return _clip_id


func frame_count() -> int:
	return int(_clip.get("frames", 0))


func layer_count() -> int:
	return _layers.size()


## The frame on screen now. -1 before setup.
func current_frame() -> int:
	return _frame


func is_running() -> bool:
	return _running


func _process(delta: float) -> void:
	advance(delta * time_scale)


## Moves the clip on by `delta` seconds. Called every frame while running; tests call it directly.
func advance(delta: float) -> void:
	if not _running:
		return
	_elapsed += delta
	var frames := frame_count()
	var fps := int(_clip.get("fps", 0))
	var loop := str(_clip.get("loop", "loop"))
	var steps := int(floor(_elapsed * fps))
	var frame := SpriteSheet.frame_at(_elapsed, frames, fps, loop)
	var done := false
	if loop == "once":
		done = steps >= frames - 1
	elif _cycles > 0:
		done = steps >= frames * _cycles
		if done:
			frame = frames - 1
	if frame != _frame:
		_show(frame)
	if done:
		_running = false
		set_process(false)
		finished.emit()


func _show(frame: int) -> void:
	_frame = frame
	for i in _layers.size():
		_layers[i].texture = SpriteSheet.cell(_clip, _strips[i], _variation, frame)
