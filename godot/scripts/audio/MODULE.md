# godot/scripts/audio

**Purpose.** Plays the sound effects that `tools/audio_export` generates from `data/audio/sfx.json`.

**Files.**
- `sfx_player.gd` (`SfxPlayer`): reads `assets/sfx/index.json`, loads each WAV it lists, and plays sounds through a pool of four `AudioStreamPlayer` nodes. `load_index(path)` returns how many sounds loaded. `play(name)` returns `true` when it starts a sound and `false`, with no error, for an unknown name. `has_sound(name)` says whether a name is loaded. `load_settings(path)` reads mute and volume from a `ConfigFile` and remembers the path; `save_settings()` writes them there without discarding other sections such as the window size, and the `changed` signal fires when either setting changes. `reset_to_defaults()` restores full volume and unmuted output. A missing file keeps the defaults, and saving before loading a path does nothing.

**Use.** The view creates one `SfxPlayer`, adds it to the tree and calls `load_index()` with the index path, then `load_settings()` with `user://settings.cfg`, before it builds its controls. It connects `changed` to `save_settings()`, so every mute or volume change is written at once. There is no autoload. A sound is played by name and each name is a stable event (`ui_move`, `build`, `day_end`, and so on), so a rename in the data is a rename in the view.

**Dependencies.** `assets/sfx/` (generated; see `tools/audio_export/MODULE.md`). The WAVs are loaded with `load()`, so Godot's import must have run; the committed `.import` files cover this. The smoke test in `godot/tests/smoke_boundary.gd` loads and plays every sound in the index.
