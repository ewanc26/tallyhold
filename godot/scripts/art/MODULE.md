# godot/scripts/art

**Purpose.** Shows the generated sprites and animation clips. Reads only `assets/`, never game state.

**Files.**
- `sprite_sheet.gd` (`SpriteSheet`): reads `assets/animations/index.json`, picks a clip's frame for a time, and cuts a cell from a strip PNG.
- `clip_player.gd` (`ClipPlayer`): plays one clip by stacking its strips as layers, back to front, at an integer scale.

**Dependencies.** The generator output in `godot/assets/` (`tools/asset_export`). No simulation types.
