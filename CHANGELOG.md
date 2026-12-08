# Changelog

All notable changes to Tallyhold. Versions follow [Semantic Versioning](https://semver.org/)
(pre-1.0: minor bumps for features, patch bumps for fixes and polish).
`tools/release.sh` reads the section for a version out of this file to build
the GitHub release notes, so keep the `## [x.y.z] - date` headings exact.

## [Unreleased]

### Added

- The day's status line says how many residents paid no rent because they were below the rent threshold, so a falling income has a visible cause.
- The headless replay runs rent level, elevator capacity, elevator car and landmark commands, so a replay can reproduce a run that uses them. ([#82](https://github.com/ewanc26/tallyhold/pull/82))
- The tower has a late-game coin sink: landmarks. The sidebar's landmark button builds the next one for a price that rises with each (4,000, then 8,000, and so on, up to six). Each landmark adds one contentment to every resident a day, which lets a tower charge a dearer rent and keep its residents. Saves are format version 7, and older saves load with none. ([#77](https://github.com/ewanc26/tallyhold/pull/77))
- The elevator can carry more. The player can add capacity, one resident more per trip for each upgrade (up to four), and up to two extra cars. Each car makes its own trips and costs upkeep. A full shaft carries 120 residents a day. The commute and the congestion penalty both follow what the shaft can carry, so a tower no longer tops out at ten residents. Saves are format version 6, and older saves load with the starting capacity and one car. ([#75](https://github.com/ewanc26/tallyhold/pull/75))
- A row under the top bar shows how the last day paid for itself: income, upkeep and net, and it names any upkeep that went unpaid. It is empty until a day has ended, and a new game or a loaded save clears it. ([#74](https://github.com/ewanc26/tallyhold/pull/74))
- A line under the top bar says what the tower needs: open jobs, residents out of work and free rooms. Each count is in words, so it reads without colour. ([#73](https://github.com/ewanc26/tallyhold/pull/73))
- The sidebar has a rent button that cycles the rent level, and it shows the rent a resident pays and the mood change each day. The top bar shows the tower's upkeep for a day. ([#72](https://github.com/ewanc26/tallyhold/pull/72))
- The player sets the rent. Four levels (60, 100, 140 and 200 per cent of the base rent) trade income against contentment: a cheap rent keeps residents happier, and a dear one earns more only while they stay above the rent threshold. The level is saved, and older saves load at the starting level. ([#71](https://github.com/ewanc26/tallyhold/pull/71))
- The tower now has running costs. Each day it pays upkeep for its floors (homes 2, offices 3, parks 1), 2 for each shop, and 1 for each elevator speed tier, after the day's income. The day summary shows the upkeep, and a day that cannot pay it in full says so, and residents lose satisfaction. ([#70](https://github.com/ewanc26/tallyhold/pull/70))
- Each floor ends in a thin dark rule along its bottom edge, so a new floor reads as its own slab rather than one tall room. ([#69](https://github.com/ewanc26/tallyhold/pull/69))
- The build-kind picker shows the selected kind's price beside its button, floor or shop, and a pharmacy has a pixel cross. Choosing a kind now shows what it costs before it is built. ([#67](https://github.com/ewanc26/tallyhold/pull/67))
- Pause and Settings wear pixel icons: two bars for Pause and a gear for Settings, in the top bar and the sidebar. ([#66](https://github.com/ewanc26/tallyhold/pull/66))
- The status line under the tower marks its messages: a check for a finished command, a warning for a refused one, and no icon for a day's summary. The words are unchanged. ([#64](https://github.com/ewanc26/tallyhold/pull/64))
- Sidebar actions wear pixel-art icons: a house for Build home, a tree for park, an office block, a cafe cup, a lift arrow for the elevator, a crate for restock, a figure for staff and an hourglass for End day. ([#61](https://github.com/ewanc26/tallyhold/pull/61))
- Sidebar actions show what they cost: a pixel coin and its price sit beside Build home, park, office and cafe, Upgrade elevator and Restock shop. The price is gold when the coins cover it and dimmed when they do not. ([#60](https://github.com/ewanc26/tallyhold/pull/60))
- The park's fountain plays: its water moves over the floor, and the spread no longer paints a still one. ([#58](https://github.com/ewanc26/tallyhold/pull/58))
- Residents show how content they are in the rooms: a resident with low satisfaction is dimmed and idles more slowly, and a content one is in full colour at the normal pace. No text is added. ([#53](https://github.com/ewanc26/tallyhold/pull/53))
- Residents commute through the tower: when the car opens at their home floor, they walk off to work, and workers walk from the shaft to their desks as the car reaches their job floor. The commute plays as the day's trips run, and it changes no numbers. ([#52](https://github.com/ewanc26/tallyhold/pull/52))
- The hidden hive now gives each resident a shop and a job score. Residents use the nearby shop they score highest, shop demand and empty-shop satisfaction follow those choices, and the Staff office action lets the hive choose both an open office and the unemployed resident with the highest job score. Both heads learn from the day's reward; saves are format version 4, and versions 1 to 3 still load. ([#44](https://github.com/ewanc26/tallyhold/pull/44))
- The status line under the tower reports each resolved day's elevator trips, arrivals, departures and coins earned, so the day-end and income sounds always have a visual equivalent. ([#43](https://github.com/ewanc26/tallyhold/pull/43))
- A Slow animations option in Settings halves the speed of the elevator car, its doors and the day's trips. It is saved with the other settings and does not change the simulation. The setting is off by default. ([#46](https://github.com/ewanc26/tallyhold/pull/46))
- A Hold to confirm option in Settings makes Overwrite and Delete need a held press instead of a click, so a stray press cannot replace or delete a save. It is off by default and is saved with the other settings. ([#47](https://github.com/ewanc26/tallyhold/pull/47))
- Floors have no text on them now: the floor number sits in a gutter, and staff, shelves and residents show the day's state in the room. Each floor and the lobby read as indoor rooms, with a ceiling and lights, and furniture on the floor line: beds and plants in homes, desks and partitions in offices, shelves and a counter in shops, and a fountain and hedge in the park. The lobby has a reception desk, benches and plants beside the shaft. The art stays in the lobby template, so the template count is unchanged. ([#50](https://github.com/ewanc26/tallyhold/pull/50)) ([#51](https://github.com/ewanc26/tallyhold/pull/51))
- Each floor now shows a full-width pixel-art room behind its text: home wallpaper and wood, office windows and carpet, shop awning and chequered floor, and park sky, bushes and grass. The room art lives in the lobby template's floor slot, so the template count is unchanged. ([#49](https://github.com/ewanc26/tallyhold/pull/49))
- A Text size option in Settings sets the interface text to 100%, 125% or 150%, and the labels, menus and panels resize at once. The choice is saved with the other settings. The debug overlay keeps its fixed size. ([#48](https://github.com/ewanc26/tallyhold/pull/48))
- Debug builds can edit a save from the headless CLI (`--edit` with a typed JSON patch) or from buttons on the diagnostics overlay. Edits are range- and reference-checked, each write keeps the previous file as `.bak`, and `--unsafe` skips the checks for testing broken states while logging every write. Every save written in a debug build is tagged `edited`, and the tag stays in the file (save format version 3; versions 1 and 2 still load). ([#42](https://github.com/ewanc26/tallyhold/pull/42))
- The headless CLI replays a decimal seed and command list (`--replay`), records a state hash per day, and compares the run with a saved state or expected day hashes, naming the first day that diverged. ([#42](https://github.com/ewanc26/tallyhold/pull/42))
- The CLI can write a scenario's final state with `--save`, so a replay has a saved state to compare against. ([#42](https://github.com/ewanc26/tallyhold/pull/42))
- A main menu opens on launch with Continue (enabled when a save exists), New tower, Load game, Settings, Controls and Quit. Escape or the sidebar Pause button opens a pause menu with Resume, Save game, Load game, Settings, Controls and Main menu. ([#42](https://github.com/ewanc26/tallyhold/pull/42))
- A Credits and support screen opens from the main menu and the pause menu, is fully controller-navigable, names who made the game, and links the developer's support pages (website, GitHub, Liberapay and Ko-fi). ([#42](https://github.com/ewanc26/tallyhold/pull/42))
- The Credits and support screen shows the game version from `project.godot`, whether the build is a developer or release build, and the Godot and platform versions. ([#42](https://github.com/ewanc26/tallyhold/pull/42))
- Debug builds show a persistent DEBUG BUILD banner and a read-only diagnostics overlay (F3 / R3) with the current state hash, every day's hash, residents, shops, offices, elevator, hive weights, rule firings and the event log. The headless CLI prints each day's events and state hash (schema version 2), and the diagnostics are compiled out of release exports. ([#42](https://github.com/ewanc26/tallyhold/pull/42))
- Save game and Load game use three save slots. The slot screen shows each slot's day, coins and save date, Load game only offers slots that hold a save, and Continue resumes the most recently written slot. An existing `user://save.json` is slot 1, so older saves still load. ([#42](https://github.com/ewanc26/tallyhold/pull/42))
- Saving over an occupied slot asks for confirmation, and Cancel or Escape returns to the slot list without writing. ([#42](https://github.com/ewanc26/tallyhold/pull/42))
- Delete a save removes a chosen slot and its backup after a confirmation, and Load game is disabled once no save is left. ([#42](https://github.com/ewanc26/tallyhold/pull/42))
- Screenshots of the main menu, save slots, pause menu, Settings and Controls in `docs/screenshots`, regenerated by `scripts/tools/capture_menus.gd`. ([#42](https://github.com/ewanc26/tallyhold/pull/42))
- The interface uses generated nine-slice pixel-art panels, buttons and focus rings, plus a 320×180 rooftop backdrop, exported from `tools/asset_export/ui_art.py`. ([#42](https://github.com/ewanc26/tallyhold/pull/42))
- A Settings panel groups the sound-effect mute and volume controls. The header's Settings button or Start / O opens and closes it, and both settings persist between launches in `user://settings.cfg`. ([#42](https://github.com/ewanc26/tallyhold/pull/42))
- A Reset to defaults button in Settings restores full volume and unmutes effects. ([#42](https://github.com/ewanc26/tallyhold/pull/42))
- The game window's size, maximized state and fullscreen mode are saved in `user://settings.cfg` when it closes and restored on the next launch. ([#42](https://github.com/ewanc26/tallyhold/pull/42))
- A Fullscreen toggle in Settings switches the window mode without the OS and keeps focus on the toggle. ([#42](https://github.com/ewanc26/tallyhold/pull/42))
- The interface scales with the window, so fullscreen stays readable instead of rendering at the base window size. ([#42](https://github.com/ewanc26/tallyhold/pull/42))
- An Integer scaling setting keeps pixel art crisp at whole-number scales, is saved with the window state, and prevents the window shrinking below the base size while it is on. ([#42](https://github.com/ewanc26/tallyhold/pull/42))
- A Reset display action in Settings returns to a windowed window with fractional scaling at the 1280×720 base size, whatever the current mode or scaling, and saves it immediately. ([#42](https://github.com/ewanc26/tallyhold/pull/42))
- A display change in Settings shows a brief Saved confirmation once the window state is written. ([#42](https://github.com/ewanc26/tallyhold/pull/42))
- F11 or the gamepad Back button toggles fullscreen without opening Settings, and an open Settings panel follows the change. ([#42](https://github.com/ewanc26/tallyhold/pull/42))
- A Controls screen in Settings remaps every keyboard and gamepad binding slot, refuses an input already in use, saves changes immediately, updates the header hints, and resets to the defaults. ([#42](https://github.com/ewanc26/tallyhold/pull/42))
- Display toggles save as soon as the window mode settles instead of waiting for the window to close. ([#42](https://github.com/ewanc26/tallyhold/pull/42))
- Window resizes save once they settle, so a resized window is kept even without closing the game. ([#42](https://github.com/ewanc26/tallyhold/pull/42))
- Maximizing the window saves its state immediately, without waiting for the window to close. ([#42](https://github.com/ewanc26/tallyhold/pull/42))
- Fullscreen changes made outside Settings are saved after the transition settles. ([#42](https://github.com/ewanc26/tallyhold/pull/42))
- An env-gated screenshot harness captures twelve game states for visual review. ([#42](https://github.com/ewanc26/tallyhold/pull/42))
- A hidden hive network decides whether residents below the leave threshold stay, and learns once a day from satisfaction and income. The hive has no interface yet, and saves now carry its weights (save format version 2; version 1 saves still load). ([#29](https://github.com/ewanc26/tallyhold/pull/29))
- Sound effects for the buttons, a rejected command, a built floor, the day's income and elevator trips, and save and load. They are generated from `data/audio/sfx.json` the same way as the art. ([#31](https://github.com/ewanc26/tallyhold/pull/31))
- Build office and Build cafe buttons, a data-driven build-kind picker for all floor and shop types, plus Restock shop and Staff office actions, so the shop and office commands are reachable from the HUD. ([#32](https://github.com/ewanc26/tallyhold/pull/32))
- Save game and Load game buttons. Each save keeps the previous one as a backup, and a load from the backup says so. ([#25](https://github.com/ewanc26/tallyhold/pull/25))
- The lobby car animates: it closes its doors, runs once per elevator trip and opens them. Parks show their fountain, residents with a job walk, and a Build park button is in the action row. ([#18](https://github.com/ewanc26/tallyhold/pull/18))
- A park amenity floor, placed like any other floor, with a placeholder cost. ([#17](https://github.com/ewanc26/tallyhold/pull/17))
- Citizens play an idle animation in their floor panel, from the generated clip index. ([#16](https://github.com/ewanc26/tallyhold/pull/16))

### Changed

- Each shop type sets its own upkeep in its file under `data/shops/`. Every shop still costs 2 a day, so nothing changes until the types are tuned apart. ([#81](https://github.com/ewanc26/tallyhold/pull/81))
- Landmarks cost more as the tower grows. The price rises by one base price for every ten floors above the first ten, so the late-game sink keeps pace with a large tower's income. Towers under ten floors pay the same as before. ([#79](https://github.com/ewanc26/tallyhold/pull/79))
- The "Upgrade elevator" button is now "Upgrade elevator speed", so it reads apart from the new capacity button. ([#75](https://github.com/ewanc26/tallyhold/pull/75))
- The build-kind picker in the sidebar reads "Build park" rather than "Build selected: park", wears the kind's pixel icon where it has one, and its cycle buttons name the kinds either side ("< pharmacy", "office >"). ([#65](https://github.com/ewanc26/tallyhold/pull/65))
- The top bar shows the tower's name, then the coins, the day and the elevator's speed, each with a pixel icon, instead of one line of text. ([#63](https://github.com/ewanc26/tallyhold/pull/63))
- The status line under the tower says "done" when a command goes through, and gives the reason in a sentence when it does not (for example "Not enough coins."), instead of showing internal codes. ([#59](https://github.com/ewanc26/tallyhold/pull/59))
- Debug diagnostics text grows when the window is smaller than the 1280×720 base size, so it stays readable, and long lines wrap instead of clipping. ([#42](https://github.com/ewanc26/tallyhold/pull/42))
- Save game and Load game open the slot picker instead of reading or writing one save file, and the sidebar's direct Save game and Load game buttons are removed. ([#42](https://github.com/ewanc26/tallyhold/pull/42))
- The elevator car now rides the shaft after a day resolves, visiting up to four floors with a ding and its doors opening at each stop before returning to the lobby. ([#42](https://github.com/ewanc26/tallyhold/pull/42))
- The tower view stacks floors vertically above the lobby, with one continuous elevator shaft on the left and the car at lobby level; the controls move to a sidebar and the tower scrolls as it grows. ([#42](https://github.com/ewanc26/tallyhold/pull/42))
- Bakery, bookshop, clothing, electronics, florist and pharmacy have their own demand, restock and price numbers instead of the cafe's. Each earns within half to twice the cafe over 30 days, so none is a trap or dominates. ([#26](https://github.com/ewanc26/tallyhold/pull/26))
- Shopfronts have a width per shop type (cafe and electronics 3 cells, bakery and pharmacy 2, clothing and bookshop 4, florist 3), and the lobby lift car is redrawn larger with a floor display, doors and a button panel. ([#14](https://github.com/ewanc26/tallyhold/pull/14))
- Placeholder art: the home mirror, gym machines, park fountain, round plants and lobby car are redrawn as clear objects. ([#12](https://github.com/ewanc26/tallyhold/pull/12))
- Placeholder sprites are drawn pixel art now: each citizen, furniture, shop and room variant reads as its object, not a coloured bar, and each shop type has its own sign and goods. ([#11](https://github.com/ewanc26/tallyhold/pull/11))

### Fixed

- A tall tower's elevator car moves smoothly on its longest trips. Past eight floors, each extra floor lengthens the trip, so a car crossing a tower of over a hundred floors no longer flashes past the rows. ([#80](https://github.com/ewanc26/tallyhold/pull/80))
- Residents stop moving in once the elevator cannot carry them all in a day. A tower that filled past its shaft used to lose most of its residents within days, as each one took the commute and congestion penalties. ([#78](https://github.com/ewanc26/tallyhold/pull/78))
- The elevator car no longer drops to the lobby when a day ends while it is still on its way up. It carries on from where it is and travels down to the lobby, and a floor built mid-trip no longer resets it. ([#76](https://github.com/ewanc26/tallyhold/pull/76))
- Shorts and sandals follow each citizen's skin tone; before, they showed one fixed skin colour. ([#23](https://github.com/ewanc26/tallyhold/pull/23))
- Citizen layers draw in a data-driven order, so hats sit over hair. ([#10](https://github.com/ewanc26/tallyhold/pull/10))

### Added

- Animations for citizens (idle and walk), the lobby elevator (doors open and close, car moving) and the amenity fountain (water), defined as data in `data/animations/` and exported as frame strips with an index. ([#15](https://github.com/ewanc26/tallyhold/pull/15))
- The Milestone 1 spike: a C# simulation core with base-ten quantisation and a data-driven rule engine, a Godot front-end whose `SimCore` facade emits one `DayResolved` signal per day, a headless CLI, and a boundary smoke test. Shipped with the repository's shared flow: CI gate, flow checks, dependabot, licence, contributing guide and house-style README. ([#1](https://github.com/ewanc26/tallyhold/pull/1))
- Shop and office floors with stock, demand, restocking and staffing. ([#4](https://github.com/ewanc26/tallyhold/pull/4))
- Full gamepad navigation with explicit focus neighbours, data-driven default bindings and hold-to-confirm controls. ([#7](https://github.com/ewanc26/tallyhold/pull/7))
- Template and variation data with placeholder sprite atlases from a stdlib generator, and six new shop types (bakery, clothing, electronics, pharmacy, bookshop, florist). ([#8](https://github.com/ewanc26/tallyhold/pull/8))
- Citizens have a skin tone: a body slot draws the face, neck and arms in one of six skin tones, and the glasses are three rows tall. ([#13](https://github.com/ewanc26/tallyhold/pull/13))
