# data/templates

**Purpose.** One file per asset template (brief section 5). Each declares its canvas, anchor and named variation slots. Slot counts are data here, not implied by code.

**Layout.**
- `citizen.json`, `furniture.json`, `shop.json`, `office.json`, `home.json`, `lobby.json`, `amenity.json`.
- Every file holds `id` (equal to the file name), `canvas` (`width`, `height` in pixels), `anchor` (`x`, `y`), and `slots`.
- A slot holds `id`, `styles` (the number of shapes), `swaps` (palette swaps per style) and `box` (the area the element is drawn in, a guide for the painter in `tools/asset_export/painters.py`).
- Cell-based templates (`furniture`, `shop`, `office`, `home`, `lobby`, `amenity`) set `cellPx` 16. Furniture sets a `footprint`. Shop sets `width` (2 to 4 cells) and `heightCells` 3. A shop variation row may set `cells` (2 to 4, default 4) for its frontage; every slot of one shop type must share it.
- `citizen.json` may set `drawOrder`: the slot ids back to front (body, shoes, trousers, shirt, hair, glasses, hat). Every slot must appear exactly once. Without it, layers draw in slot-list order.
- A slot may set `poses` (whole number, default 1): the number of painter frames for animation. The lobby car and the amenity park fixture set 3. Clips in `data/animations/` name the poses they use.
- Shop slots apply to every shop type in `data/shops/`, so the shop's `perSet` is `shopType`.

**Variant count per template.** A slot yields `styles` x `swaps` variants. Citizen: 100 (body 6, hat 8, hair 12, glasses 6, shirt 40, trousers 24, shoes 4). Furniture: 69. Shop: 12 per shop type. Office: 48. Home: 48. Lobby: 66 (34 for the lobby, 16 for the floor spreads, 16 for the furniture layer). Amenity: 72. Total: 487 with seven shop types loaded.

**Budget.** `data/asset_budget.json` (one level up) holds the template and variant bounds that `tools/asset_export` checks. Seven templates, as decided in brief section 9. Shop types are variation sets, not templates. The file keeps the bounds declared.

**Dependencies.** Read by `tools/asset_export`, which checks these files against `data/variations/` and `data/palettes/`.
