# godot/scripts/art

**Purpose.** Shows the generated sprites and animation clips. Reads only `assets/`, never game state. The views decide what to show; this folder only draws it.

**Files.**
- `sprite_sheet.gd` (`SpriteSheet`): reads `assets/animations/index.json` (clips, timing, strips) and `assets/sprites/<template>_atlas.*` (static variations). Picks a clip's frame for a time, cuts a cell from a strip PNG, and cuts a static variation from the atlas.
- `clip_player.gd` (`ClipPlayer`): plays one clip by stacking its strips as layers, back to front, at an integer scale. Emits `finished` once a clip stops. Plays forever, once, or for a number of cycles.
- `lobby_panel.gd` (`LobbyPanel`): the lobby's background and shaft (static), with the car animated over them. Each day runs the car once per elevator trip, between closing and opening the doors. The car look follows the elevator speed.

**Timing and art choices.** Frame counts, fps and loop modes are in `data/animations/`. The fountain's style (2) is in `FloorPanel`, taken from the same data. The car look is `speed - 1`, clamped to the car variations: a presentation choice, not a rule.

**Dependencies.** The generator output in `godot/assets/` (`tools/asset_export`). No simulation types; a day's trip count and speed arrive as plain numbers from the view.
