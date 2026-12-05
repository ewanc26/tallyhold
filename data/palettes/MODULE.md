# data/palettes

**Purpose.** The shared master palette (brief 5.1). Every sprite variant takes its colours from this list. A variation's palette value picks the hue family for its drawn ramp, and the drawing code takes its outline, skin and neutral colours from fixed indexes.

**Layout.**
- `master.json` holds `size` (89) and `colours`, one integer per entry (0xRRGGBB). The list length must equal `size`, colours must be unique, and each must fit in 24 bits.
- Indexes 0 to 63 are eight hue families of eight steps each: `family * 8 + step`. The families run round the hue wheel: 0 red, 1 gold, 2 olive, 3 green, 4 teal, 5 blue, 6 violet, 7 magenta. Step 0 is the darkest, step 7 the palest.
- Indexes 64 to 70 were appended for skin (64 light, 65 mid, 66 shade) and neutrals (67 cool white, 68 light grey, 69 mid grey, 70 dark grey). The family ramps have no neutrals, and skin and greys cannot come from a hue.
- Indexes 71 to 88 were appended for six skin tones, three each (light, mid, shade). Each light leans warm and each shade leans cool (rose to violet). The citizen body's swap n draws tone n:

| Swap (skin tone) | Light | Mid | Shade | Body palette value |
| --- | --- | --- | --- | --- |
| 0, lightest | 71 | 72 | 73 | 72 |
| 1 | 74 | 75 | 76 | 75 |
| 2 | 77 | 78 | 79 | 78 |
| 3 | 80 | 81 | 82 | 81 |
| 4 | 83 | 84 | 85 | 84 |
| 5, darkest | 86 | 87 | 88 | 87 |

  The body variant's `palette` value is its tone's mid index, so the six body rows are distinct. `shading.SKIN_TONES` holds the same mapping.

**Rules.**
- A variation refers to a colour by its index into `colours`. Indices are 0 to `size` - 1.
- Reordering or editing an entry changes every sprite that uses it. Append only when a colour must change, and regenerate the atlases in the same change. Entries 0 to 70 have not moved since the palette grew to 89.
- Drawing code uses the roles in `tools/asset_export/shading.py` (`OUTLINE` is index 40, the dark cool navy used for every outline). Change a role there, not in the drawing code.

**Dependencies.** Read by `tools/asset_export`. Nothing in `godot/scripts` reads it yet.
