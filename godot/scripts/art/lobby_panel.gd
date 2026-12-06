class_name LobbyPanel
extends Control
## The lobby: background and shaft from the lobby atlas, with the elevator car animated over them.
## After a day with elevator trips, the car closes its doors, runs once per trip, and opens them again.
## The car's look follows the elevator's speed: a faster lift shows a later car variation.
## Presentation only: the trip count comes from the day report, and the clips' timing comes from data.

const TEMPLATE := "lobby"
const OPEN := "lobby.doors_open"
const CLOSE := "lobby.doors_close"
const MOVING := "lobby.car_moving"

var _car: ClipPlayer
var _variation := 0
var _queue: Array = []


## `with_room` false gives only the animated car, for a tower shaft that draws its own wall and room.
func _init(with_room := true) -> void:
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	if with_room:
		add_child(_static_layer("background"))
		add_child(_static_layer("shaft"))
	_car = ClipPlayer.new()
	_car.finished.connect(_next)
	add_child(_car)
	var clip_data := SpriteSheet.clip(OPEN)
	custom_minimum_size = Vector2(int(clip_data.get("frameWidth", 0)), int(clip_data.get("frameHeight", 0))) * ClipPlayer.SCALE
	_car.setup(OPEN, _variation)


## A layer that does not move: the first variation of a slot from the lobby atlas, drawn at the same scale as the car.
func _static_layer(slot: String) -> TextureRect:
	var layer := TextureRect.new()
	layer.texture = SpriteSheet.static_slot(TEMPLATE, slot)
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	layer.stretch_mode = TextureRect.STRETCH_SCALE
	layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return layer


## Sets the car look for this elevator speed. The car keeps its pose; the next run uses the new look.
func set_speed(speed: int) -> void:
	var variation := clampi(speed - 1, 0, maxi(_car_variations() - 1, 0))
	if variation == _variation:
		return
	_variation = variation
	if not is_busy():
		_car.setup(OPEN, _variation)


## Runs the car for a day's trips in place. No trips leaves the doors open. A new day replaces any run still going.
func run_day(trips: int) -> void:
	if trips <= 0:
		if is_busy():
			_queue.clear()
			_car.setup(OPEN, _variation)
		return
	_queue = [
		{"clip": CLOSE, "cycles": 0},
		{"clip": MOVING, "cycles": trips},
		{"clip": OPEN, "cycles": 0},
	]
	_next()


## Plays one clip directly, replacing any sequence still running. Zero cycles means a loop, for a car in motion.
## TowerShaft uses this to time the doors around its floor visits; run_day keeps the lobby sequence.
func play_clip(clip: String, cycles: int = 0) -> void:
	_queue.clear()
	_car.setup(clip, _variation, cycles)


func is_busy() -> bool:
	return _car.is_running() or not _queue.is_empty()


func car_frame() -> int:
	return _car.current_frame()


## Scales the car's clip timing. 1.0 is normal speed.
func set_time_scale(scale: float) -> void:
	_car.time_scale = scale


## Moves the car on by `delta` seconds. Tests use this; in the game the car's own process does it.
func tick(delta: float) -> void:
	_car.advance(delta)


func _next() -> void:
	if _queue.is_empty():
		return
	var step: Dictionary = _queue.pop_front()
	_car.setup(str(step["clip"]), _variation, int(step["cycles"]))


func _car_variations() -> int:
	var strips: Array = SpriteSheet.clip(OPEN).get("strips", [])
	if strips.is_empty():
		return 0
	return Array((strips[0] as Dictionary).get("variations", [])).size()
