class_name TowerShaft
extends Control
## The tower's elevator shaft: one continuous wall on the far left of every floor, with the car at the bottom
## (the lobby level). The car reuses LobbyPanel's sequence and speed logic; only the car layer is drawn here.

const FRAME := Vector2i(60, 144)
const CAR_OFFSET := Vector2(-180, 0)

var _wall: TextureRect
var _car: LobbyPanel


func _init() -> void:
	clip_contents = true
	custom_minimum_size = Vector2(FRAME.x, 0)
	size_flags_vertical = Control.SIZE_EXPAND_FILL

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


func set_speed(speed: int) -> void:
	_car.set_speed(speed)


func run_day(trips: int) -> void:
	_car.run_day(trips)


func is_busy() -> bool:
	return _car.is_busy()


func car_frame() -> int:
	return _car.car_frame()


func tick(delta: float) -> void:
	_car.tick(delta)


## The car's frame is 288 wide with the car art at x 180..239. Shift it left so that art sits in the shaft column.
func _place_car() -> void:
	_car.position = Vector2(CAR_OFFSET.x, size.y - FRAME.y)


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
