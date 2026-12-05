class_name SpriteSheet
extends RefCounted
## Reads the generated sprite data and cuts textures out of it. Pure lookup: it caches parsed data and textures,
## and holds no game state.
##   assets/animations/index.json       clips; strips are listed back to front, so draw them in list order
##   assets/animations/<strip file>     one row per variation, one cell per frame
##   assets/sprites/<template>_atlas.*  every static variation of a template; frames give x and y in the atlas PNG

const INDEX_PATH := "res://assets/animations/index.json"
const ANIMATIONS_DIR := "res://assets/animations/"
const SPRITES_DIR := "res://assets/sprites/"

static var _index: Dictionary = {}
static var _sheets: Dictionary = {}
static var _cells: Dictionary = {}
static var _atlases: Dictionary = {}
static var _statics: Dictionary = {}


static func index() -> Dictionary:
	if _index.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(INDEX_PATH))
		if typeof(parsed) == TYPE_DICTIONARY:
			_index = parsed
	return _index


## The clip entry for an id such as "citizen.idle", or an empty dictionary when there is none.
static func clip(clip_id: String) -> Dictionary:
	for entry in index().get("clips", []):
		if str(entry.get("id", "")) == clip_id:
			return entry
	return {}


## Which frame to show at a time. Loop wraps, once stops on the last frame, ping_pong runs forward then back.
static func frame_at(elapsed: float, frames: int, fps: int, loop: String) -> int:
	if frames <= 1 or fps <= 0:
		return 0
	var step := int(floor(maxf(elapsed, 0.0) * fps))
	match loop:
		"once":
			return mini(step, frames - 1)
		"ping_pong":
			var period := 2 * (frames - 1)
			var phase := posmod(step, period)
			return phase if phase < frames else period - phase
		_:
			return posmod(step, frames)


## One cell of a strip: the variation at `variation_index` (wrapped to the strip's count), at `frame`.
## Returns null when the strip has no variations or its sheet is missing.
static func cell(clip_data: Dictionary, strip: Dictionary, variation_index: int, frame: int) -> Texture2D:
	var variations: Array = strip.get("variations", [])
	if variations.is_empty():
		return null
	var row := posmod(variation_index, variations.size())
	var frame_index := clampi(frame, 0, int(clip_data.get("frames", 1)) - 1)
	var key := "%s|%d|%d" % [strip.get("file", ""), row, frame_index]
	if not _cells.has(key):
		var sheet := _sheet(str(strip.get("file", "")))
		if sheet == null:
			return null
		var width := int(clip_data.get("frameWidth", 0))
		var height := int(clip_data.get("frameHeight", 0))
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(frame_index * width, row * height, width, height)
		_cells[key] = atlas
	return _cells[key]


## The row of a strip whose variation has the given style, or 0 when none does.
## Styles come from the template's atlas, so a clip can show one style of a fixture (the fountain is style 2).
static func row_with_style(strip: Dictionary, template: String, style: int) -> int:
	var frames := _atlas(template).get("by_id", {}) as Dictionary
	var ids: Array = strip.get("variations", [])
	for i in ids.size():
		if int(frames.get(str(ids[i]), {}).get("style", -1)) == style:
			return i
	return 0


## A static variation from a template's atlas, by its id such as "lobby.background-00-0". Null if unknown.
static func static_cell(template: String, variation_id: String) -> Texture2D:
	var entry: Dictionary = _atlas(template).get("by_id", {}).get(variation_id, {})
	return _static_region(template, entry)


## The first static variation of a slot, for a layer that is not animated.
static func static_slot(template: String, slot: String) -> Texture2D:
	for entry in _atlas(template).get("frames", []):
		if str(entry.get("slot", "")) == slot:
			return _static_region(template, entry)
	return null


static func _static_region(template: String, entry: Dictionary) -> Texture2D:
	if entry.is_empty():
		return null
	var atlas := _atlas(template)
	var key := "%s|%s" % [template, entry.get("id", "")]
	if not _statics.has(key):
		var texture := AtlasTexture.new()
		texture.atlas = atlas.get("texture")
		texture.region = Rect2(int(entry.get("x", 0)), int(entry.get("y", 0)),
			int(atlas.get("frameWidth", 0)), int(atlas.get("frameHeight", 0)))
		_statics[key] = texture
	return _statics[key]


static func _atlas(template: String) -> Dictionary:
	if not _atlases.has(template):
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(
			SPRITES_DIR + template + "_atlas.json"))
		var parsed: Dictionary = data if typeof(data) == TYPE_DICTIONARY else {}
		var by_id := {}
		for entry in parsed.get("frames", []):
			by_id[str(entry.get("id", ""))] = entry
		parsed["by_id"] = by_id
		parsed["texture"] = load(SPRITES_DIR + template + "_atlas.png") as Texture2D
		_atlases[template] = parsed
	return _atlases[template]


static func _sheet(file: String) -> Texture2D:
	if not _sheets.has(file):
		_sheets[file] = load(ANIMATIONS_DIR + file) as Texture2D
	return _sheets[file]
