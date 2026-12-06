class_name SfxPlayer
extends Node
## Plays the sound effects that tools/audio_export writes to assets/sfx.
##   assets/sfx/index.json   the sound names and their WAV files
##   assets/sfx/<file>.wav   imported by Godot as an AudioStreamWAV
## The view creates one SfxPlayer, adds it to the tree, and calls load_index() with the index path. Sounds play
## through a small pool of players, so one press that causes several sounds does not cut the others off.
## An unknown name returns false and does nothing.

const POOL_SIZE := 4
const VOLUME_STEPS := [20, 40, 60, 80, 100]
const DEFAULT_VOLUME_PERCENT := 100
const DEFAULT_MUTED := false

signal changed

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _volume_percent := DEFAULT_VOLUME_PERCENT
var _muted := DEFAULT_MUTED
var _settings_path := ""


func _ready() -> void:
	for i in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)
	_apply_volume()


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


## Sets the effect level from 0 to 100. Changes apply to sounds already playing.
func set_volume_percent(percent: int) -> void:
	var next := clampi(percent, 0, 100)
	if next == _volume_percent:
		return
	_volume_percent = next
	_apply_volume()
	changed.emit()


func volume_percent() -> int:
	return _volume_percent


## Mutes or unmutes every pooled player. The chosen volume is kept for unmuting.
func set_muted(muted: bool) -> void:
	if muted == _muted:
		return
	_muted = muted
	_apply_volume()
	changed.emit()


func is_muted() -> bool:
	return _muted


## Restores full volume and unmuted output. Emits changed once if anything differed, so the view saves it.
func reset_to_defaults() -> void:
	if _muted == DEFAULT_MUTED and _volume_percent == DEFAULT_VOLUME_PERCENT:
		return
	_muted = DEFAULT_MUTED
	_volume_percent = DEFAULT_VOLUME_PERCENT
	_apply_volume()
	changed.emit()


## Loads mute and volume from a ConfigFile, if it exists, and remembers the path for save_settings().
## A missing or malformed file keeps the current settings.
func load_settings(path: String) -> void:
	_settings_path = path
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return
	_muted = bool(config.get_value("sound", "muted", DEFAULT_MUTED))
	var volume := int(config.get_value("sound", "volume", DEFAULT_VOLUME_PERCENT))
	_volume_percent = volume if VOLUME_STEPS.has(volume) else DEFAULT_VOLUME_PERCENT
	_apply_volume()


## Writes the current mute and volume to the path given to load_settings(). Does nothing before that.
## The existing file is loaded first, so other sections such as the window size survive.
func save_settings() -> void:
	if _settings_path.is_empty():
		return
	var config := ConfigFile.new()
	config.load(_settings_path)
	config.set_value("sound", "muted", _muted)
	config.set_value("sound", "volume", _volume_percent)
	var error := config.save(_settings_path)
	if error != OK:
		push_warning("SfxPlayer: cannot save settings to %s" % _settings_path)


## The dB applied to the pool. Tests use this to check the setting reached the players.
func output_db() -> float:
	if _players.is_empty():
		return -80.0
	return _players[0].volume_db


## Plays a loaded sound. Returns false, with no error, when the name is unknown, the sound is muted, or the player
## is not in the tree.
func play(sound_name: StringName) -> bool:
	var key := StringName(sound_name)
	if _muted or not _streams.has(key) or _players.is_empty():
		return false
	var player := _pick_player()
	player.stream = _streams[key]
	player.play()
	return true


## Applies the current level, or silence when muted, to every pooled player.
func _apply_volume() -> void:
	var db := -80.0
	if not _muted and _volume_percent > 0:
		db = linear_to_db(float(_volume_percent) / 100.0)
	for player in _players:
		player.volume_db = db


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
