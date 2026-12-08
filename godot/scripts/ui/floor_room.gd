class_name FloorRoom
extends HBoxContainer
## One floor as a room with no text on it. The floor number sits in a narrow gutter outside the art, and everything
## else shows in the room: the spread itself, staff seated at desks (one per filled job), a shop's shelves dimming as
## its stock falls behind demand, residents asleep-or-idle by their beds, and residents with a job pacing the floor
## on their way to work. Presentation only: every number comes from the snapshot, and nothing here changes state.

const TILE := Vector2(96, 48)
const ROOM_SCALE := 3
const CARD_HEIGHT := 144
const GUTTER_WIDTH := 28
const FIGURE := Vector2(48, 72)
## The floor line: a figure's feet rest here, a few pixels above the bottom of the room.
const FEET_Y := 138.0
## Where the room's pieces sit within one tile, in the spread's own pixels (the art is scaled by ROOM_SCALE).
const SEAT_X := 42.0
const BED_X := 18.0
const PACE_SPEED := 22.0
## The park's fountain: the amenity's style 2, drawn over the bare tile at FOUNTAIN_X in the spread's own pixels, and
## repeated with every tile across the room. The clip plays its frames, so the water moves.
const FOUNTAIN_STYLE := 2
const FOUNTAIN_X := 20.0
const FOUNTAIN_REPEATS := 5
## Satisfaction shows in how a resident looks and moves. At 0 a resident is dimmed to MOOD_DIM and idles at MOOD_SLOW
## of the normal pace; at 100 they are in full colour at the normal pace.
const MOOD_DIM := 0.6
const MOOD_SLOW := 0.5
## Room styles by kind, as in the lobby template's floor slot: one per kind, and a swap per floor.
const ROOM_STYLE := {"home": 0, "office": 1, "park": 3}
const SHOP_ROOM_STYLE := 2
## The shelves sit in the spread's rows 9 to 31: the band a shop's stock dims.
const SHELF_TOP := 9.0
const SHELF_HEIGHT := 22.0
const SHELF_DIM := 0.6
## Each floor's bottom edge: a thin dark rule so a new floor reads as a slab, not one tall room.
const EDGE_HEIGHT := 3.0
const EDGE_COLOUR := Color(0.05, 0.06, 0.09, 0.6)

var floor_id := -1
var _room: Control
var _shelves: ColorRect
## Commuters on this floor: each is {node, id, mode, phase, target}. Modes: pace, leave, arrive, stand.
var _walkers: Array = []
var _clock := 0.0


func _init(floor_data: Dictionary, residents: Array) -> void:
	floor_id = int(floor_data.get("id", -1))
	var kind := str(floor_data.get("kind", "unknown"))
	var is_shop := bool(floor_data.get("is_shop", kind not in ["home", "office", "park", "unknown"]))
	name = "floor_%d" % floor_id
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(0, CARD_HEIGHT)
	add_theme_constant_override("separation", 0)

	var gutter := Label.new()
	gutter.name = "floor_number"
	gutter.text = str(floor_id)
	gutter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gutter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	gutter.custom_minimum_size = Vector2(GUTTER_WIDTH, CARD_HEIGHT)
	gutter.add_theme_color_override("font_color", Color(0.64, 0.663, 0.71, 1))
	UiText.track(gutter, 13)
	add_child(gutter)

	_room = Control.new()
	_room.name = "room"
	_room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room.custom_minimum_size = Vector2(0, CARD_HEIGHT)
	_room.clip_contents = true
	add_child(_room)

	var style := int(ROOM_STYLE.get(kind, SHOP_ROOM_STYLE if is_shop else -1))
	if style >= 0:
		var backdrop := TextureRect.new()
		backdrop.name = "room_background"
		backdrop.texture = _scaled_room(style, floor_id % 4)
		backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		backdrop.stretch_mode = TextureRect.STRETCH_TILE
		backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
		backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_room.add_child(backdrop)
	_room.add_child(_floor_edge())

	if kind == "park":
		_add_fountains()
	if is_shop:
		_add_shelves(floor_data)
	if bool(floor_data.get("is_office", int(floor_data.get("jobs", 0)) > 0)):
		_seat_staff(int(floor_data.get("filled", 0)))
	for r in residents:
		if int(r.get("home_floor_id", -1)) == floor_id:
			_place_resident(r)
	set_process(not _walkers.is_empty())


## The floor's bottom rule. It sits over the art and under the figures, and ignores the mouse.
static func _floor_edge() -> ColorRect:
	var edge := ColorRect.new()
	edge.name = "floor_edge"
	edge.color = EDGE_COLOUR
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	edge.offset_top = -EDGE_HEIGHT * ROOM_SCALE
	return edge


## Dims the shelves in proportion to how far stock falls short of demand, so a shop reads as empty or stocked.
func _add_shelves(floor_data: Dictionary) -> void:
	var stock := int(floor_data.get("stock", 0))
	var demand := maxi(int(floor_data.get("demand", 0)), 1)
	var short := clampf(1.0 - float(stock) / float(demand), 0.0, 1.0)
	_shelves = ColorRect.new()
	_shelves.name = "shelves_short"
	_shelves.color = Color(0, 0, 0, SHELF_DIM * short)
	_shelves.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shelves.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shelves.anchor_top = SHELF_TOP / TILE.y
	_shelves.anchor_bottom = (SHELF_TOP + SHELF_HEIGHT) / TILE.y
	_room.add_child(_shelves)


## The fountain plays over each tile repeat. The clip's frames are the tile's fixture size, so each sits at the spread's
## fountain position, scaled like the spread.
func _add_fountains() -> void:
	var clip := SpriteSheet.clip("amenity.fountain_water")
	var strips: Array = clip.get("strips", [])
	var row := 0
	if not strips.is_empty():
		row = SpriteSheet.row_with_style(strips[0], "amenity", FOUNTAIN_STYLE)
	for repeat in FOUNTAIN_REPEATS:
		var fountain := ClipPlayer.new()
		fountain.setup("amenity.fountain_water", row)
		fountain.position = Vector2((FOUNTAIN_X + float(repeat) * TILE.x) * ROOM_SCALE, 0.0)
		_room.add_child(fountain)


## One member of staff at each filled desk, across the room: the desks repeat with every tile.
func _seat_staff(filled: int) -> void:
	for i in filled:
		var figure := _figure("citizen.idle", i)
		figure.position = Vector2(_tile_x(SEAT_X, i), FEET_Y - FIGURE.y)
		_room.add_child(figure)


## A resident with a job walks the floor; one without stands by the bed.
func _place_resident(resident: Dictionary) -> void:
	var resident_id := int(resident.get("id", 0))
	if int(resident.get("job_floor_id", -1)) >= 0:
		_add_walker(resident_id, "pace", float(_walkers.size()) * 0.37, 0.0)
	else:
		var idle := _figure("citizen.idle", resident_id)
		idle.position = Vector2(_tile_x(BED_X, resident_id % 3), FEET_Y - FIGURE.y)
		_apply_mood(idle, int(resident.get("satisfaction", 0)))
		_room.add_child(idle)


## Dims and slows a figure in proportion to its resident's satisfaction, from 0 (discontent) to 100 (content).
static func _apply_mood(figure: ClipPlayer, satisfaction: int) -> void:
	var content := clampf(float(satisfaction) / 100.0, 0.0, 1.0)
	var shade := MOOD_DIM + (1.0 - MOOD_DIM) * content
	figure.modulate = Color(shade, shade, shade, 1.0)
	figure.time_scale = MOOD_SLOW + (1.0 - MOOD_SLOW) * content


func _add_walker(resident_id: int, mode: String, phase: float, start_x: float) -> Dictionary:
	var walker := _figure("citizen.walk", resident_id)
	walker.position = Vector2(start_x, FEET_Y - FIGURE.y)
	_room.add_child(walker)
	var entry := {"node": walker, "id": resident_id, "mode": mode, "phase": phase, "target": 0.0}
	_walkers.append(entry)
	set_process(true)
	return entry


## A commuter leaves for work: the doors of the floor they live on opened for the car. They walk to the shaft and go.
func commute_out(resident_id: int) -> bool:
	for walker in _walkers:
		if int(walker["id"]) == resident_id and walker["mode"] == "pace":
			walker["mode"] = "leave"
			return true
	return false


## A worker arrives at their job: they come in from the shaft and walk to the desk for their place in the room.
func commute_in(resident_id: int, seat_index: int) -> void:
	var entry := _add_walker(resident_id, "arrive", 0.0, -FIGURE.x)
	entry["target"] = _tile_x(SEAT_X, seat_index)


func _process(delta: float) -> void:
	_clock += delta
	var span := maxf(_room.size.x - FIGURE.x, 0.0)
	var keep: Array = []
	for walker in _walkers:
		var node := walker["node"] as Control
		match walker["mode"]:
			"pace":
				var t := _clock * PACE_SPEED / maxf(span, 1.0) + float(walker["phase"])
				var fraction := absf(fposmod(t, 2.0) - 1.0)
				node.position.x = span * (1.0 - fraction)
			"leave":
				node.position.x -= PACE_SPEED * 2.0 * delta
				if node.position.x < -FIGURE.x:
					if node.get_parent():
						node.get_parent().remove_child(node)
					node.free()
					continue
			"arrive":
				var target: float = walker["target"]
				node.position.x = move_toward(node.position.x, target, PACE_SPEED * 2.0 * delta)
				if is_equal_approx(node.position.x, target):
					walker["mode"] = "stand"
					(node as ClipPlayer).setup("citizen.idle", int(walker["id"]))
		keep.append(walker)
	_walkers = keep
	set_process(not _walkers.is_empty())


static func _figure(clip: String, variation: int) -> ClipPlayer:
	var figure := ClipPlayer.new()
	figure.setup(clip, variation)
	return figure


## The x position for a figure centred on a piece, at the nth repeat of the tile across the room.
static func _tile_x(offset: float, repeat: int) -> float:
	return offset * ROOM_SCALE - FIGURE.x / 2.0 + float(repeat) * TILE.x * ROOM_SCALE


static func _scaled_room(style: int, swap: int) -> Texture2D:
	var frame := SpriteSheet.static_cell("lobby", "lobby.floor-%02d-%d" % [style, swap]) as AtlasTexture
	if frame == null or frame.atlas == null:
		return null
	var img := frame.atlas.get_image()
	if img == null:
		return null
	img = img.get_region(Rect2i(Vector2i(frame.region.position), Vector2i(frame.region.size)))
	img.resize(img.get_width() * ROOM_SCALE, img.get_height() * ROOM_SCALE, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(img)
