class_name FloorPanel
extends RefCounted
## Builds the panel for one floor from a snapshot entry. Every floor gets the generic panel: it names the kind, so an
## unknown kind still reads clearly. A park also shows its fountain. Each resident on the floor walks if they have a
## job, else stands idle. Every field is read with a default, so a partial or unexpected entry never crashes the view.

## The fountain is the park fixture's style 2, as set in data/animations/amenity.json. Art, not timing.
const FOUNTAIN_STYLE := 2
## Floor backgrounds come from the lobby template's floor slot: one style per kind of room, and a swap per floor.
## Shops share style 2, and kinds without a style get no background.
const ROOM_STYLE := {"home": 0, "office": 1, "park": 3}
const SHOP_ROOM_STYLE := 2
const ROOM_SCALE := 3
const ROOM_DIM := Color(0.5, 0.5, 0.5, 1)

const FLOOR_CARD := preload("res://scenes/ui/floor_card.tscn")


static func build(floor_data: Dictionary, residents: Array) -> PanelContainer:
	var floor_id := int(floor_data.get("id", -1))
	var kind := str(floor_data.get("kind", "unknown"))

	var panel := FLOOR_CARD.instantiate() as PanelContainer
	panel.name = "floor_%d" % floor_id
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var box := panel.get_node("Margin/Box") as VBoxContainer

	var title := box.get_node("Title") as Label
	UiText.track(title, 18)
	title.text = "Floor %d: %s  (%d / %d)" % [
		floor_id, _display_name(kind), int(floor_data.get("occupants", 0)), int(floor_data.get("capacity", 0))]

	var detail := box.get_node("Detail") as Label
	detail.text = "Kind: %s" % kind
	detail.add_theme_color_override("font_color", Color(0.64, 0.663, 0.71, 1))

	var jobs := int(floor_data.get("jobs", 0))
	var filled := int(floor_data.get("filled", 0))
	var stock := int(floor_data.get("stock", 0))
	var demand := int(floor_data.get("demand", 0))
	var is_office := bool(floor_data.get("is_office", jobs > 0))
	var is_shop := bool(floor_data.get("is_shop", kind not in ["home", "office", "park", "unknown"]))
	if is_office:
		var office_line := Label.new()
		office_line.text = "Jobs: %d / %d filled" % [filled, jobs]
		box.add_child(office_line)
	if is_shop:
		var shop_line := Label.new()
		shop_line.text = "Stock: %d   Demand: %d" % [stock, demand]
		box.add_child(shop_line)

	_add_room_background(panel, floor_id, kind, is_shop)

	if kind == "park":
		box.add_child(_fountain())

	for r in residents:
		if int(r.get("home_floor_id", -1)) != floor_id:
			continue
		var row := HBoxContainer.new()
		box.add_child(row)
		row.add_child(_figure(r))
		var line := Label.new()
		var satisfaction := int(r.get("satisfaction", 0))
		var job_floor_id := int(r.get("job_floor_id", -1))
		var job_text := "job: floor %d" % job_floor_id if job_floor_id >= 0 else "job: none"
		var resident_id := int(r.get("id", 0))
		line.text = "Resident %d  satisfaction %d  %s  %s" % [resident_id, satisfaction, status_icon(satisfaction), job_text]
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(line)
	return panel


static func status_icon(satisfaction: int) -> String:
	if satisfaction >= 60:
		return "[+] content"
	if satisfaction >= 40:
		return "[=] settled"
	return "[!] unhappy"


## A full-width room spread behind the floor's text, tiled across the card and dimmed so the text reads.
static func _add_room_background(panel: PanelContainer, floor_id: int, kind: String, is_shop: bool) -> void:
	var style := int(ROOM_STYLE.get(kind, SHOP_ROOM_STYLE if is_shop else -1))
	if style < 0:
		return
	var room := TextureRect.new()
	room.name = "room_background"
	room.texture = _scaled_room(style, floor_id % 4)
	room.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	room.stretch_mode = TextureRect.STRETCH_TILE
	room.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room.modulate = ROOM_DIM
	room.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_child(room)
	panel.move_child(room, 0)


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


static func _fountain() -> ClipPlayer:
	var fountain := ClipPlayer.new()
	var clip_data := SpriteSheet.clip("amenity.fountain_water")
	var strips: Array = clip_data.get("strips", [])
	var row := 0
	if not strips.is_empty():
		row = SpriteSheet.row_with_style(strips[0], "amenity", FOUNTAIN_STYLE)
	fountain.setup("amenity.fountain_water", row)
	# The fixture frame is 64x48; draw it at 2x so it reads as a fixture without making the card a full art panel.
	fountain.custom_minimum_size = Vector2(128, 96)
	return fountain


static func _figure(resident: Dictionary) -> ClipPlayer:
	var figure := ClipPlayer.new()
	var commuting := int(resident.get("job_floor_id", -1)) >= 0
	figure.setup("citizen.walk" if commuting else "citizen.idle", int(resident.get("id", 0)))
	return figure


static func _display_name(kind: String) -> String:
	return kind.replace("_", " ").capitalize()
