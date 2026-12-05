class_name ClipPlayer
extends Control
## Plays one clip from assets/animations by stacking its strips as layers, back to front, in index order.
## Each layer shows the variation for this figure: the index of a variation wraps to the strip's count.
## Pixels are drawn at an integer scale with nearest filtering, so the pixel art stays crisp.

const SCALE := 3

var _clip: Dictionary = {}
var _strips: Array = []
var _layers: Array[TextureRect] = []
var _variation := 0
var _elapsed := 0.0
var _frame := -1
var _done := false


func setup(clip_id: String, variation: int) -> void:
	_clip = SpriteSheet.clip(clip_id)
	_variation = variation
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
	_done = false
	_show(0)
	set_process(frame_count() > 1)


func frame_count() -> int:
	return int(_clip.get("frames", 0))


func layer_count() -> int:
	return _layers.size()


## The frame on screen now. -1 before setup.
func current_frame() -> int:
	return _frame


func _process(delta: float) -> void:
	if _done:
		return
	_elapsed += delta
	var loop := str(_clip.get("loop", "loop"))
	var frame := SpriteSheet.frame_at(_elapsed, frame_count(), int(_clip.get("fps", 0)), loop)
	if frame != _frame:
		_show(frame)
	if loop == "once" and frame == frame_count() - 1:
		_done = true


func _show(frame: int) -> void:
	_frame = frame
	for i in _layers.size():
		_layers[i].texture = SpriteSheet.cell(_clip, _strips[i], _variation, frame)
