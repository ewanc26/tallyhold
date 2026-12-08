# tools/asset_export

**Purpose.** Turns the template and variation data (`data/`) into sprite layers, atlases, a palette swatch and interface art under `godot/assets/`. Every variation is drawn by code, from the master palette, in a small pixel-art style. The art is still placeholder, but each object now reads as what it is: a figure with hair, hats, shirts and trousers; furniture as desks, beds, sofas, plants, televisions and appliances; shopfronts whose awning, sign and goods differ by type; and rooms as offices, homes, a lift and gym, park and lounge fixtures. Hand-drawn art goes in `art/source/<template>/<slot>/<variation name>.png`, one PNG per variation at the template's canvas size. A slot with a source folder uses those PNGs instead of the painters.

Brief 5.1 named layered Aseprite files. That is superseded by per-slot PNG layers, which any editor can export (for example Pixelorama or LibreSprite).

**Run.**

```sh
python3 tools/asset_export/export.py            # data/ to godot/assets/
python3 tools/asset_export/export.py --out DIR --source DIR --data DIR
```

Python 3 standard library only. The same data gives byte-identical output, so the tool never writes timestamps, always uses the same zlib level, and draws with integer arithmetic only.

## The art approach

The rules below follow the pixel-art references listed at the end. Each is applied in code:

- **Limited palette.** A sprite uses a handful of master palette entries: typically 4 to 6 per variation, and at most 20 (`test_art.py` enforces the cap). The busiest variations are the bookshop and clothing goods (17 to 19) and a few office desk bays (12 to 13); they are the first candidates for a redraw. Master indexes are `family * 8 + step`: eight hue families (red, gold, olive, green, teal, blue, violet, magenta), each with eight steps from darkest to palest. `shading.py` picks ramps from these.
- **Hue-shifted ramps.** A light leans one family toward gold, and a shadow leans toward blue or violet (`WARM` and `COOL` in `shading.py`). Shadows are not darker copies of their own hue.
- **One light.** Light comes from the top left. `Canvas.slab` lights the top and left edges and shades the bottom and right edges. `Canvas.sphere` does the same for rounded shapes.
- **Outlines on objects, not tiles.** Characters and objects get one outline colour (`shading.OUTLINE`, a dark cool navy, never black), added to the outside of each layer's silhouette. Lobby backgrounds and the shaft are environment, so they are not outlined.
- **Readable silhouettes first.** Each style is a distinct outer shape before detail. Heights and step lengths vary, so edges do not line up into tangents.
- **Isometry only where it shows depth.** The game is a front elevation. Desks, counters and beds show depth only through a lit top band, so no 2:1 isometric step is used.

## Files

- `export.py`: command line entry point; `run()` loads, validates, builds and writes.
- `loader.py`: reads the JSON files and raises `DataError` with every problem found.
- `validate.py`: checks canvas and anchor, slot boxes, variation grids (styles x swaps), palette indices, shop types, the animation clips (through `anim_check.py`), and the budget in `data/asset_budget.json`.
- `anim_check.py`: checks each clip in `data/animations/`: name, fps (1 to 30), loop mode, frame count (2 to 8), slots, styles, shifts (-2 to 2), and poses against each slot's `poses`.
- `anim_build.py`: paints the clip frames with the same painters, applies each frame's shift, writes the frame strips and `animations/index.json`. A shift that would push an opaque cell off the canvas is an error.
- `sources.py`: reads optional source PNGs and checks their names and sizes.
- `painters.py`: maps each template name to its painter and draws one variation onto a canvas.
- `pixels.py`: the `Canvas` (rectangles, discs, spheres, lit slabs, the outline pass, RGBA output).
- `shading.py`: hue families, ramps, the outline colour, skin, neutrals, wood, glass and hair tones.
- `citizen_art.py`, `citizen_body.py`, `citizen_head.py`: the citizen. The body layer (face, neck, arms) is drawn in one of six skin tones (`shading.SKIN_TONES`, swap n is tone n); shirts, trousers and shoes are drawn in `citizen_body.py`, and hats, hair and glasses in `citizen_head.py`.
- `furniture_art.py`, `furniture_devices.py`: desk, bed, sofa, plant, television, appliance.
- `shop_art.py`, `shop_goods.py`: shopfront layers. `shop_art.py` holds the per-type look table (`LOOKS`); unknown shop ids fall back to a deterministic hue and crates.
- `shop_front.py`: frontage geometry. A shop variation's `cells` (2 to 4, default 4) sets the drawn width; the rest of the canvas is transparent.
- `rooms_interior.py`: office (window, wall decor, desk bay with door) and home (bed, decor, personal items).
- `rooms_public.py`: lobby (backgrounds, shaft, ten car designs). The floor and furniture slots are handed to `rooms_floor.py`.
- `rooms_floor.py`: the interiors. Each floor spread is a 96 by 48 tile per kind of room: a ceiling with lights, then a wall and floor (home wallpaper, bed and rug; office glass partitions, desk bay and carpet; shop shelves, counter and chequered floor; park glass roof, hedge, fountain and tiled path). The lobby's ceiling and its furniture layer (reception desk, lounge fixture, plants) come from the same file. Furniture is stamped in from the furniture, room and amenity painters, so it keeps their outlines. Every pixel of a spread is painted and every pattern divides 96, so the tile repeats with no gap.
- `amenity_art.py`: amenity (gym equipment, park and lounge fixtures).
- `ui_art.py`: the interface art. Nine-slice frames and the menu backdrop, plus 10 twelve-by-twelve pixel icons (`ui/icon_<name>.png`: sidebar actions, the coin, calendar and elevator in the top bar) drawn from letters in `ICONS`.
- `render.py`: packs frames into strips and grids.
- `build.py`: builds all output bytes and the JSON indexes.
- `png.py`: a stdlib PNG encoder and decoder (8-bit RGB or RGBA, non-interlaced).
- `writer.py`: clears generated `sprites/`, `palettes/`, `animations/` and `ui/` files and writes the new ones.
- `tests/`: `unittest` suite. Run `python3 -I -m unittest discover -s tools/asset_export/tests` from the repository root. `test_animation.py` checks the real clip data, the validation errors, frame counts and fps, that each clip's rest frame equals the static layer, that frames add no colour to their sprite, and that the index is byte-identical across runs. `test_citizen.py` checks that the body has a variant for each of the six skin tones and that no shirt pixel is skin. `test_art.py` checks that drawn layers have an outline and at least four colours, that backgrounds have no outline, that every pixel is a master palette entry, and that the seven shopfronts differ. `test_ui.py` checks the interface frame sizes and slice margins, that every pixel is a palette entry, that the focus ring has a transparent centre, and that the backdrop is opaque.

## Layout notes

- The citizen's body slot is back-most (`drawOrder` starts with `body`). Its face, neck, arms, legs and feet are drawn in the skin tone of its swap, so the shirt layer holds only the shirt. Shorts leave the knees clear and sandals sit over the bare foot, so both follow the skin tone with no skin-tone variants of those garments. Garments that overlap the arms leave those cells to the body: the trousers clear them, and the shirt and trousers outlines skip them. Where a trouser leg meets an arm, the outline is now the trouser colour, not navy; no other cell changed.
- The glasses box is three rows (rows 6 to 8), so each lens is a frame row over two rows of glass.
- Hat style 0 and glasses style 0 are "none" and draw an empty layer, as brief 5.2 allows.
- A shop variation may set `cells` (2 to 4). Every slot of one shop type must agree, so the layers line up. A narrower front is drawn from the left edge, and each layer stops at its edge (no outline past it).
- The lobby car box is 20 by 18 pixels at (60, 26). The car has a one-row floor display, two doors with a centre seam, and a button panel.
- Shop layers draw in slot order: awning, sign, goods, counter, lighting. The counter layer holds the wall, window frame, door and counter, and leaves the window open so the goods show through.
- The office door sits inside the `desk_bay` slot, and the window in `signage`, so each room element keeps its slot box.

## Animation

Clips are data, in `data/animations/<template>.json` (schemaVersion 1). Each clip has a `name`, an `fps` (whole number, 1 to 30), a `loop` mode, a list of `frames` (2 to 8), and optionally `slots` (default: every slot) and `styles` (default: all).

- `loop`: `loop` repeats the frames, `ping_pong` plays them forwards then backwards, `once` plays them and holds the last frame.
- A frame may hold `dx` and `dy` (whole numbers from -2 to 2), which move every slot of the clip, and `slots`, which gives one slot its own `[dx, dy]` instead. A frame may also hold `pose`, the painter's frame number. Poses need a slot `poses` count in the template (default 1); the car and the park fixture have three.
- A frame with no shift and pose 0 is the static sprite. The clip's first frame is that rest pose in every clip except `doors_close`, which starts open.
- Frames are painted by code, so a variation's source PNG (see Layout notes) is not used for its animation.

Clips in the data today: `citizen.idle` (2 frames at 2 fps, so 500 ms each: the figure drops 1 px while the legs stay), `citizen.walk` (4 frames at 10 fps, the legs step by 1 px), `lobby.doors_open` and `lobby.doors_close` (3 poses each at 8 fps, once), `lobby.car_moving` (2 frames at 4 fps, the car bobs 1 px), and `amenity.fountain_water` (3 poses at 4 fps, the drops move along their arcs, for style 2 only).

**Frame strips.** `animations/<template>/<clip>/<slot>.png`: one row per variation of the slot (in data order), one cell per frame, each cell the template's canvas size. `animations/index.json` lists every clip with `id` (`template.name`), `fps`, `loop`, `frames`, `frameWidth`, `frameHeight` and `strips`, and each strip names its slot, its file (relative to `animations/`) and its variation ids in row order. Strips are listed back to front in the template's draw order, so a layer stack can draw them in list order.

**Budget.** Animation frames are not variations. They draw on existing variations, so they do not count toward the variant budget in `data/asset_budget.json`, which is unchanged.

**Outputs.** `sprites/layers/<template>/<slot>.png`, `sprites/<template>_atlas.png` with `sprites/<template>_atlas.json`, `palettes/master.png` and `palettes/master.json`, and the interface textures under `ui/` with `ui/index.json` (each entry names its size, slice margin and whether its centre is transparent). Each JSON index lists every variation with its id, slot, style, swap, palette index and atlas position. Animation outputs are listed above.

**Checks.** Any failure exits with status 1 and prints one `error:` line per problem, and nothing is written.

**Dependencies.** Reads `data/templates`, `data/variations`, `data/palettes`, `data/shops` and `data/asset_budget.json`. Writes only under `godot/assets/`. The theme loads `ui/` textures, and the sprite helpers in `godot/scripts/art` load the atlases.

**Research used.** The rules above come from these references:
- Alain Galvan, pixel art design for game dev (hue-shifted ramps): https://alaingalvan.medium.com/pixel-art-design-for-game-dev-32d22c83a296
- Raywenderlich, introduction to pixel art for games: https://www.raywenderlich.com/2888-introduction-to-pixel-art-for-games?page=2
- Wesnoth wiki, choosing your palette: https://wiki.wesnoth.org/Choosing_your_palette
- Pixel Grimoire, how to start making pixel art (light and shading): https://medium.com/pixel-grimoire/how-to-start-making-pixel-art-4-f57f51dcfa02
- ModDB Innkeep, eight ways to improve pixel art characters (outlines): https://www.moddb.com/games/innkeep/tutorials/eight-ways-to-improve-your-pixel-art-characters
- PixelJoint, critique on isometric tangents: https://pixeljoint.com/forum/printer_friendly_posts.asp?TID=12601
- Pixel Parmesan, fundamentals of isometric pixel art (2:1 lines): https://pixelparmesan.com/fundamentals-of-isometric-pixel-art/
- Make Magazine, the complete guide to isometric art: https://makezine.com/article/craft/the-complete-guide-to-iso
- GameDev.net, colour palettes: https://gamedev.net/tutorials/4964/
