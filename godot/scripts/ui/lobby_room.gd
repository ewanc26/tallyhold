class_name LobbyRoom
extends Control
## The lobby floor at the bottom of the tower: the lobby room background and furniture tiled across the row, with no text.
## The elevator car itself is drawn by TowerShaft, so the shaft stays one column.

const ROOM_SIZE := Vector2i(288, 144)
const SCALE := 3


func _init() -> void:
	custom_minimum_size = Vector2(0, ROOM_SIZE.y)

	add_child(_tiled_layer(_scaled_layer("background")))
	add_child(_tiled_layer(_scaled_layer("furniture")))



## A lobby layer (background or furniture) scaled 3x, so STRETCH_TILE repeats one room-width across the tower.
static func _scaled_layer(slot: String) -> Texture2D:
	var frame := SpriteSheet.static_slot("lobby", slot) as AtlasTexture
	if frame == null or frame.atlas == null:
		return null
	var img := frame.atlas.get_image()
	if img == null:
		return null
	var crop := Rect2i(Vector2i(frame.region.position), Vector2i(frame.region.size))
	img = img.get_region(crop)
	img.resize(ROOM_SIZE.x, ROOM_SIZE.y, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(img)


static func _tiled_layer(texture: Texture2D) -> TextureRect:
	var layer := TextureRect.new()
	layer.texture = texture
	layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layer.stretch_mode = TextureRect.STRETCH_TILE
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return layer
