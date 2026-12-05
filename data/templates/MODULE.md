# data/templates

**Purpose.** One file per asset template (brief section 5). Each declares its canvas, anchor and named variation slots. Slot counts are data here, not implied by code.

**Layout.**
- `citizen.json`, `furniture.json`, `shop.json`, `office.json`, `home.json`, `lobby.json`, `amenity.json`.
- Every file holds `id` (equal to the file name), `canvas` (`width`, `height` in pixels), `anchor` (`x`, `y`), and `slots`.
- A slot holds `id`, `styles` (the number of shapes), `swaps` (palette swaps per style) and `box` (where the placeholder shape is drawn).
- Cell-based templates (`furniture`, `shop`, `office`, `home`, `lobby`, `amenity`) set `cellPx` 16. Furniture sets a `footprint`. Shop sets `width` (2 to 4 cells) and `heightCells` 3.
- Shop slots apply to every shop type in `data/shops/`, so the shop's `perSet` is `shopType`.

**Variant count per template.** A slot yields `styles` x `swaps` variants. Citizen: 94. Furniture: 69. Shop: 12 per shop type. Office: 48. Home: 48. Lobby: 34. Amenity: 72. Total: 449 with seven shop types loaded.

**Budget.** `data/asset_budget.json` (one level up) holds the template and variant bounds that `tools/asset_export` checks. The brief's section 5.7 says "about 12" templates, but sections 5.2 to 5.6 name seven. The file records both bounds, so the discrepancy is visible and the count stays declared.

**Dependencies.** Read by `tools/asset_export`, which checks these files against `data/variations/` and `data/palettes/`.
