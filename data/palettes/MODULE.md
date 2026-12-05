# data/palettes

**Purpose.** The shared master palette (brief 5.1). Every placeholder sprite variant takes its colour from this list, and a palette swap is an index into it.

**Layout.**
- `master.json` holds `size` (64) and `colours`, one integer per entry (0xRRGGBB). The list length must equal `size`, colours must be unique, and each must fit in 24 bits.

**Rules.**
- A variation refers to a colour by its index into `colours`. Indices are 0 to `size` - 1.
- Reordering or editing an entry changes every sprite that uses it. Append only when a colour must change, and regenerate the atlases in the same change.

**Dependencies.** Read by `tools/asset_export`. Nothing in `godot/scripts` reads it yet.
