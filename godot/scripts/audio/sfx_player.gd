class_name SfxPlayer
extends Node
## Plays the sound effects that tools/audio_export writes to assets/sfx.
##   assets/sfx/index.json   the sound names and their WAV files
##   assets/sfx/<file>.wav   imported by Godot as an AudioStreamWAV
## The view creates one SfxPlayer, adds it to the tree, and calls load_index() with the index path. Sounds play
## through a small pool of players, so one press that causes several sounds does not cut the others off.
## An unknown name returns false and does nothing.

const POOL_SIZE := 4

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	for i in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)


## Loads every sound the index lists. Returns how many loaded. A bad index or a missing file is reported, not fatal.
func load_index(index_path: String) -> int:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(index_path))
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("sounds"):
		push_error("SfxPlayer: no sound index at %s" % index_path)
		return 0
	var folder := index_path.get_base_dir()
	for entry in parsed["sounds"]:
		var stream := load(folder.path_join(str(entry["file"]))) as AudioStream
		if stream == null:
			push_error("SfxPlayer: cannot load %s" % entry["file"])
			continue
		_streams[StringName(entry["name"])] = stream
	return _streams.size()


func has_sound(sound_name: StringName) -> bool:
	return _streams.has(StringName(sound_name))


## Plays a loaded sound. Returns false, with no error, when the name is unknown or the player is not in the tree.
func play(sound_name: StringName) -> bool:
	var key := StringName(sound_name)
	if not _streams.has(key) or _players.is_empty():
		return false
	var player := _pick_player()
	player.stream = _streams[key]
	player.play()
	return true


## The next idle player in turn, or the next one in turn if all are busy (that one is cut short).
func _pick_player() -> AudioStreamPlayer:
	var count := _players.size()
	for offset in count:
		var index := (_next + offset) % count
		if not _players[index].playing:
			_next = (index + 1) % count
			return _players[index]
	var busy := _players[_next]
	_next = (_next + 1) % count
	return busy
