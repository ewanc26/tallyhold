class_name SpriteSheet
extends RefCounted
## Reads assets/animations/index.json and cuts frame cells out of the strip PNGs.
## Pure lookup: it holds caches of parsed data and textures, and no game state.
## Strips are listed back to front, so a caller that draws them in list order gets the right layering.

const INDEX_PATH := "res://assets/animations/index.json"
const ANIMATIONS_DIR := "res://assets/animations/"

static var _index: Dictionary = {}
static var _sheets: Dictionary = {}
static var _cells: Dictionary = {}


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


static func _sheet(file: String) -> Texture2D:
	if not _sheets.has(file):
		_sheets[file] = load(ANIMATIONS_DIR + file) as Texture2D
	return _sheets[file]
