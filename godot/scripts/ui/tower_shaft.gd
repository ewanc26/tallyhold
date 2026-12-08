class_name TowerShaft
extends Control
## The tower's elevator shaft: one continuous wall on the far left of every floor, with the car at lobby level.
## After a day resolves, the car closes its doors, rides to the day's floors, opens and closes at each stop, and
## returns to the lobby. The car reuses LobbyPanel's clips and speed logic; the travel plan lives here.

signal floor_opened
## Emitted when the doors open at a visited floor, with that floor's id. The lobby does not emit it.
signal stop_opened(floor_id: int)

const FRAME := Vector2i(60, 144)
const CAR_OFFSET := Vector2(-180, 0)

## A tower can have hundreds of floors, but the day's animation stays short: visit at most this many.
const VISIT_CAP := 4
const DWELL_SECONDS := 0.18
const MIN_TRAVEL_SECONDS := 0.18
const MAX_TRAVEL_SECONDS := 0.85
## Past LONG_TRIP_FLOORS, each further floor adds this much to the longest trip, so a 40-floor shaft still moves smoothly.
const LONG_TRIP_FLOORS := 8.0
const EXTRA_SECONDS_PER_FLOOR := 0.05

const CLOSE_CLIP := "lobby.doors_close"
const OPEN_CLIP := "lobby.doors_open"
const MOVING_CLIP := "lobby.car_moving"

var _wall: TextureRect
var _car: LobbyPanel
var _speed := 3
var _plan: Array = []
var _step_kind := ""
var _step_seconds := 0.0
var _step_elapsed := 0.0
var _travel_from := 0.0
var _travel_to := 0.0
var _time_scale := 1.0
var _doors_open := false


func _init() -> void:
	clip_contents = true
	custom_minimum_size = Vector2(FRAME.x, 0)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	set_process(false)

	_wall = TextureRect.new()
	_wall.texture = _scaled_shaft_texture()
	_wall.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_wall.stretch_mode = TextureRect.STRETCH_TILE
	_wall.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_wall.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wall.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_wall)

	_car = LobbyPanel.new(false)
	_car.size = Vector2(FRAME.x, FRAME.y)
	add_child(_car)
	resized.connect(_place_car)
	_place_car()


## Scales the day's travel and dwell timing and the car's clips. 1.0 is normal speed.
func set_time_scale(scale: float) -> void:
	_time_scale = scale
	_car.set_time_scale(scale)


func set_speed(speed: int) -> void:
	_speed = maxi(speed, 1)
	_car.set_speed(speed)


## Runs a day's trips. `stops` are floor-row tops in the shaft's coordinates, top floor first, and `floor_ids` gives
## each stop's floor id in the same order. At most one visit per floor and VISIT_CAP visits, so the day stays legible.
## No trips, or no floors, sends the car back to the lobby. The car never jumps: a day that arrives while it is
## still on the way carries on from its current height, and the return to the lobby is measured when it starts.
func run_day(trips: int, stops: Array = [], floor_ids: Array = []) -> void:
	# An idle car rests at the lobby, so one that has not been laid out yet starts there.
	if _step_kind == "" and _plan.is_empty():
		_car.position.y = _lobby_y()
	_plan.clear()
	_step_kind = ""
	_step_seconds = 0.0
	_step_elapsed = 0.0
	var away := not _at_lobby()

	if trips <= 0 or stops.is_empty():
		if not away:
			if _car.is_busy():
				_car.play_clip(OPEN_CLIP)
			set_process(false)
			return
		_append_close_if_open(away)
		_plan.append({"kind": "move", "lobby": true})
		_plan.append({"kind": "open"})
		_start_plan()
		return

	var visits := mini(trips, mini(stops.size(), VISIT_CAP))
	_append_close_if_open(away)
	for i in visits:
		_plan.append({"kind": "move", "y": float(stops[i])})
		_plan.append({"kind": "open", "ding": true, "floor_id": int(floor_ids[i]) if i < floor_ids.size() else -1})
		_plan.append({"kind": "dwell"})
		_plan.append({"kind": "close"})
	_plan.append({"kind": "move", "lobby": true})
	_plan.append({"kind": "open"})
	_start_plan()


func _start_plan() -> void:
	set_process(true)
	_begin_step()


## A car on the way has its doors shut, so it only closes them again when they are open (a closed door would flash).
func _append_close_if_open(away: bool) -> void:
	if not away or _doors_open:
		_plan.append({"kind": "close"})


func _at_lobby() -> bool:
	return absf(_car.position.y - _lobby_y()) < 0.5


func is_busy() -> bool:
	return not _plan.is_empty() or _step_seconds > 0.0 or _car.is_busy()


## The car's current y in the shaft's coordinates. Tests use this to check its stops.
func car_y() -> float:
	return _car.position.y


func car_frame() -> int:
	return _car.car_frame()


## Moves the car on by `delta` seconds. Tests use this; in the game the shaft's own process does it.
func tick(delta: float) -> void:
	_advance_plan(delta)
	_car.tick(delta)


func _process(delta: float) -> void:
	_advance_plan(delta * _time_scale)


func _begin_step() -> void:
	_step_elapsed = 0.0
	if _plan.is_empty():
		_step_kind = ""
		_step_seconds = 0.0
		set_process(false)
		return

	var step: Dictionary = _plan.pop_front()
	_step_kind = str(step.get("kind", ""))
	match _step_kind:
		"close":
			_doors_open = false
			_car.play_clip(CLOSE_CLIP)
			_step_seconds = _clip_seconds(CLOSE_CLIP)
		"open":
			_doors_open = true
			_car.play_clip(OPEN_CLIP)
			_step_seconds = _clip_seconds(OPEN_CLIP)
			if bool(step.get("ding", false)):
				floor_opened.emit()
			var floor_id := int(step.get("floor_id", -1))
			if floor_id >= 0:
				stop_opened.emit(floor_id)
		"dwell":
			_step_seconds = DWELL_SECONDS
		"move":
			_car.play_clip(MOVING_CLIP, 0)
			_travel_from = _car.position.y
			_travel_to = _lobby_y() if bool(step.get("lobby", false)) else float(step.get("y", _lobby_y()))
			_step_seconds = _travel_seconds(_travel_from, _travel_to)


func _advance_plan(delta: float) -> void:
	if _step_kind == "":
		return
	_step_elapsed += delta
	var fraction := clampf(_step_elapsed / maxf(_step_seconds, 0.001), 0.0, 1.0)
	if _step_kind == "move":
		_car.position.y = lerpf(_travel_from, _travel_to, fraction)
	if fraction >= 1.0:
		if _step_kind == "move":
			_car.position.y = _travel_to
		_begin_step()


func _travel_seconds(from_y: float, to_y: float) -> float:
	var floors := absf(to_y - from_y) / float(FRAME.y)
	var seconds := (0.22 + 0.10 * floors) * (3.0 / float(maxi(_speed, 1)))
	# The longest trip grows past the first floors, so a tall shaft's car never has to cross it in a flash.
	var longest := MAX_TRAVEL_SECONDS + EXTRA_SECONDS_PER_FLOOR * maxf(floors - LONG_TRIP_FLOORS, 0.0)
	return clampf(seconds, MIN_TRAVEL_SECONDS, longest)


## The clip player finishes a once clip on its last frame, after (frames - 1) / fps seconds.
func _clip_seconds(clip_id: String) -> float:
	var clip_data := SpriteSheet.clip(clip_id)
	var frames := int(clip_data.get("frames", 0))
	var fps := int(clip_data.get("fps", 0))
	if frames <= 1 or fps <= 0:
		return 0.25
	return float(frames - 1) / float(fps)


func _lobby_y() -> float:
	return maxf(size.y - float(FRAME.y), 0.0)


## The car's frame is 288 wide with the car art at x 180..239. Shift it left so that art sits in the shaft column.
## An idle car rests at the lobby, which moves with the shaft. A car on its way keeps its height, so a resize (for
## example a floor built mid-day) never drops it; the rest of its trip carries on from there.
func _place_car() -> void:
	if _car == null:
		return
	if _step_kind == "" and _plan.is_empty():
		_car.position = Vector2(CAR_OFFSET.x, _lobby_y())
	else:
		_car.position.x = CAR_OFFSET.x


## The shaft layer cropped to its opaque 20x48 column, scaled 3x so it tiles once per floor.
static func _scaled_shaft_texture() -> Texture2D:
	var frame := SpriteSheet.static_slot("lobby", "shaft") as AtlasTexture
	if frame == null or frame.atlas == null:
		return null
	var img := frame.atlas.get_image()
	if img == null:
		return null
	var crop := Rect2i(Vector2i(frame.region.position) + Vector2i(60, 0), Vector2i(20, 48))
	img = img.get_region(crop)
	img.resize(FRAME.x, FRAME.y, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(img)
