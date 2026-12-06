# Tallyhold: Project Brief

Draft v1, 05/12/2026. Tallyhold, a 2D pixel-art tower-building civilisation game in the spirit of Tiny Tower. Front-end in GDScript, back-end simulation in C#, built on Godot 4.

## 1. Summary

The player owns a single tall building, starts with an empty lobby and a slow elevator, and grows the tower one floor at a time. Floors hold shops, offices, homes and amenities. Citizens (called bitizens in Tiny Tower; we will use residents) move in, take jobs, spend money, and get unhappy or happy depending on what the player builds and does. The game is not real-time. The world advances in days that the player steps through, and it reacts to what the player does rather than following a fixed script.

Three principles drive the whole brief:

1. **Small template library, large variety.** Every visible thing comes from a handful of templates, each with many variations. Art cost stays low and the tower still looks varied.
2. **Reactive simulation.** Every player action emits events. Systems respond to those events through data-driven rules, so the tower changes in visible ways.
3. **Base-ten integers.** All gameplay values live on a 0 to 100 integer scale, with values above 10 rounded to the nearest 10. No floating point in the simulation.

## 2. Research Findings

### 2.1 Reference game: Tiny Tower

Tiny Tower is a business simulation developed by NimbleBit, released for iOS on 23/06/2011 and for Android on 16/11/2011, and classed as an incremental simulation. The player manages a multi-storey building with virtual people called bitizens and builds floors to attract residents and generate revenue ([Wikipedia](https://en.wikipedia.org/wiki/Tiny_Tower)). Features worth carrying forward, with our notes:

- **Two currencies.** Coins come from floor income. Tower Bux is a scarcer currency, earned through play and sold for real money. Tower Bux is used for expensive upgrades and for speeding things up ([Wikipedia](https://en.wikipedia.org/wiki/Tiny_Tower), [App Store listing](https://apps.apple.com/app/id422667065)). We will not copy the premium currency. This game is free-to-play with no premium features, so it uses one earned currency only.
- **Elevator as the core loop.** Bitizens appear randomly in the lobby elevator. Tapping the floor a wanted bitizen is on rewards Tower Bux ([Wikipedia](https://en.wikipedia.org/wiki/Tiny_Tower)). Upgrading the elevator's speed and efficiency is a recurring purchase ([App Store listing](https://apps.apple.com/app/id422667065)).
- **Restocking.** Shops and floors must be restocked. Fully restocking a floor can yield a bonus, and the player's job is largely managing restocks ([Giant Bomb](https://giantbomb.com/wiki/Games/Tiny_Tower)).
- **Offline progress.** Time passes even when the app is not running, so a player can queue a build or restock and close the game ([Giant Bomb](https://giantbomb.com/wiki/Games/Tiny_Tower)). We will not copy this: the game is not real-time, so nothing runs while the app is closed (see 6.8).
- **Player feedback to learn from.** Reviewers praise the per-floor design variety and the depth of the economy, but complain that the premium currency has few uses for coins once a tower is tall, and that some upgrades cost too many Bux ([App Store reviews](https://apps.apple.com/gb/app/id422667065)). Our design must give coins a long-term sink and keep every upgrade reachable through play, since this game has no paid shortcut.
- **Accessibility.** The current store listing states that the developer has not indicated accessibility features ([App Store listing](https://apps.apple.com/gb/app/id422667065)). That is a gap we can fill.

We will not reuse NimbleBit's art, names, or trade dress. We take the mechanics and feel, and build our own look.

### 2.2 Engine: Godot 4 with GDScript and C#

Godot supports GDScript and C# in the same project. Nodes can be defined in either language, and the official cross-language guide describes how they interact ([Godot docs, cross-language scripting](https://docs.godotengine.org/en/4.4/tutorials/scripting/cross_language_scripting.html)). The practical rules that shape our architecture:

- **GDScript can call C# directly.** A GDScript node can call C# methods and read or write C# fields, and marshalling casts arguments to match the signature where possible ([Godot docs](https://docs.godotengine.org/en/4.1/tutorials/scripting/cross_language_scripting.html)).
- **C# can call GDScript through `Call`.** C# uses `Call` with the method name, and Godot passes the arguments along ([Godot docs, 3.2 archive](https://docs.godotengine.org/en/3.2/getting_started/scripting/cross_language_scripting.html)).
- **Signals cross languages with `Connect`.** Connecting a GDScript signal from C# works through `Connect` with a `Callable`, because C# has no static type for GDScript signals ([Godot docs, 4.2](https://docs.godotengine.org/en/4.2/tutorials/scripting/cross_language_scripting.html)).
- **No inheritance across languages.** A GDScript file cannot inherit from a C# script, and a C# script cannot inherit from a GDScript file. Godot's team does not expect this to change ([Godot docs, 4.2](https://docs.godotengine.org/en/4.2/tutorials/scripting/cross_language_scripting.html)). The design answer is to keep a thin boundary (a facade) rather than shared base classes.
- **C# platform support is the biggest constraint.** Projects written in C# with Godot 4.2 and later support desktop platforms (Windows, Linux, macOS). Android and iOS export is experimental, with limitations ([Godot docs, C# platform support](https://docs.godotengine.org/es/4.3/tutorials/scripting/c_sharp/index.html), [Godot blog, platform state in C# for 4.2](https://godotengine.org/article/platform-state-in-csharp-for-godot-4-2/)). Earlier documentation stated that C# projects could not be exported to web, and the web gap still applies ([Godot docs, C# index](https://docs.godotengine.org/fr/4.3/tutorials/scripting/c_sharp/index.html)).

**Consequence.** A C# back-end means desktop first. A mobile or browser release needs either an experimental export path, or a GDScript port of the simulation core. Section 9 covers this decision.

### 2.3 Research gaps

We have not yet tested C# export on the target Android and iOS versions, nor measured per-call marshalling cost at our expected entity counts. Both belong in the first prototype milestone.

## 3. Goals and Non-Goals

**Goals**

- A tower that visibly changes as the player builds, staffs, restocks and upgrades it.
- A simulation that responds to player actions through rules, not hard-coded scripts.
- A 2D art pipeline built from templates and palette-swapped variations.
- Day-based pacing, where the player steps the tower forward at their own speed.
- Full controller play, with remappable bindings and sensible defaults from the first launch.

**Non-goals (v1)**

- Multiplayer or shared towers.
- Procedurally generated story or dialogue.
- Mobile and web release (see section 9).
- In-game real-money purchases, premium features, ads, or gated content. Real-time simulation or offline progress.

## 4. Accessibility Requirements

These come from the standing requirements for everything built by Ewan, and they apply to this project from day one:

- **Controller-only play.** Every menu, build action and elevator control must work with a gamepad alone.
- **No swipe-only interactions.** Any drag or swipe action needs a button equivalent.
- **Fully remappable bindings.** Every action can be rebound, including for combined inputs.
- **Zero-config defaults that suit limited right-hand dexterity.** The default layout keeps frequent actions on the left stick and the shoulder buttons, avoids rapid repeated presses, and offers a hold-to-confirm option for destructive actions.

We will also add: readable pixel-art contrast, scalable UI text, colour-blind-safe status icons (never colour alone), and an option to slow game speed.

Sound is never the only cue. Every sound effect has a visual equivalent: status text or an icon shows the same event (an accepted or rejected command, a floor built, the day's income, elevator trips, a save or a load). A player who cannot hear the game, or has muted it, still sees the result. The sound effects are generated from `data/audio/sfx.json` (see `tools/audio_export/MODULE.md`).

## 5. Asset System: Templates and Variations

All visible art is built from a small set of templates. Each template has a fixed canvas size, a fixed anchor point, and named variation slots. A variation is a palette swap, a detail swap, or both.

### 5.1 Global conventions

- Tile grid: one floor cell is 16 by 16 pixels at base resolution, and a floor is 3 cells tall. Rendering uses nearest-neighbour filtering and integer scaling only.
- Palette: a shared master palette of about 64 colours. Palette swaps use a lookup-table shader, so one art file yields many colour variants.
- Source format: one PNG per variation under `art/source/<template>/<slot>/`, at the template's canvas size, read by the build script (section 9, item 10). A slot with no source PNGs is drawn in code from the master palette. Aseprite is not used: the owner cannot buy it, and per-slot PNG layers need only a free editor.
- Runtime: citizens are composed from layers, then cached as a single texture per unique combination.

### 5.2 Citizen template

One citizen template: a 16 by 24 pixel body, drawn from back to front in this order: body, shoes, trousers, shirt, hair, glasses, hat. The body is the base figure in one of six skin tones. The table lists each slot's variations, not the draw order.

| Slot | Variations (proposed) |
| --- | --- |
| Body | 6 skin tones |
| Hat | 8 styles, including none |
| Hair | 12 styles |
| Glasses | 6 styles, including none |
| Shirt | 10 styles, each with 4 palette swaps |
| Trousers | 6 styles, each with 4 palette swaps |
| Shoes | 4 styles |

The combinations give 8 x 12 x 6 x 10 x 6 x 4 = 138,240 distinct base looks before palette swaps. Each citizen stores six integer slot indices and a skin tone index, so one save entry is small. Variation tuning should be data-driven, so new hats or shirts are added by data, not code.

### 5.3 Furniture template

One furniture template: a 16 by 16 pixel object, sized in whole floor cells, with an anchor and a footprint. Variations are by style and palette. Examples:

- Desk: 4 styles, 3 palette swaps each.
- Bed: 3 styles.
- Sofa: 4 styles.
- Plant: 5 styles.
- Television: 3 styles.
- Appliance and kitchen: 4 styles.

Furniture sets the amenity of a room, which feeds into resident satisfaction (section 6.4).

### 5.4 Shop template

One shop template: a shopfront with an awning, sign slot, window slot and counter, sized as 2 to 4 floor cells wide. The shop type is a variation set on top of the template:

- Each shop type (for example cafe, bakery, clothing, electronics, pharmacy, bookshop, florist) has its own sign, goods and counter variations.
- Within a type, variations change awning colour, sign text style, goods arrangement and lighting.
- Each shop type maps to a demand profile and a restock profile (section 6.5).

### 5.5 Office template

One office template: an interior with a desk bay, a window and a door. Slots set the number of desks (1 to 4), the decor set, and the signage. Office variations map to job types, so the player can see at a glance what a floor does.

### 5.6 Other templates

- **Home (residential) template:** similar to office, with bed and personal decor slots.
- **Lobby and elevator template:** a single lobby scene with an elevator shaft and car. Car variations set speed tier visually.
- **Floor spreads:** each floor's room is a full-width pixel-art spread that covers the whole floor, not a small object on an empty row. The spreads are the lobby template's floor slot: one style per kind of room, tiled across the floor. The seven templates do not change.
- **Amenity template:** gym, park, or lounge, with variation slots for equipment.

### 5.7 Asset budget

Decided: seven templates, not twelve. Sections 5.2 to 5.6 define seven, and shop types are counted as variations.

Templates: seven in total (citizen, furniture, shop, office, home, lobby, amenity). Shop types are variation sets under the shop template (section 5.4), so they do not count as templates. Variations: roughly 400 to 600 sprite variants, all built from palette swaps and small layer swaps. Target: one artist and one part-time pixel-art contributor for six months, with the tooling built by the developer.

### 5.8 Animation

Animation is data-defined. Each template may have clips in `data/animations/`, and the asset exporter draws their frames with the same painters as the static sprites.

- A clip sets a frame rate in whole frames per second, a loop mode (loop, ping pong, or once), and two to eight frames. A frame moves the drawn pixels by whole pixels, up to two in each direction, and may pick a painter pose, such as an open door.
- Citizens: an idle clip of two frames at 2 fps, so each frame lasts about 500 ms, where the figure drops 1 pixel; and a walk clip of four frames at 10 fps, with the legs stepping.
- Lobby elevator: door open and close clips of three poses each, and a car-moving clip that bobs the car.
- Amenity fountain: a water clip of three frames at 4 fps, where the drops move along their arcs.
- Frames keep the static sprite's canvas size and palette, so they are drawn from the master palette only. Animation frames are not sprite variations, so they do not count toward the budget in section 5.7.

The exporter writes the frame strips and `godot/assets/animations/index.json`, and the front-end plays them. Citizens idle when they have no job and walk when they have one (a reading of the snapshot, since the sim has no per-resident motion). The lobby car runs once per elevator trip, between closing and opening its doors. The park's fountain plays over its fixture. Animation is presentation only and never changes simulation state (section 6.8).

## 6. Simulation Design

### 6.1 Scale rule

Every gameplay value is an integer from 0 to 100.

- Values from 0 to 10 are stored and shown at full integer precision.
- Values above 10 are rounded to the nearest 10, with ties rounding up. For example, 14 becomes 10, 15 becomes 20, 94 becomes 90, and 95 becomes 100.
- The rounding is applied when a value is stored, not only when it is displayed. That keeps the stored state on the same base-ten grid and stops rounding drift from building up over time.

This is an interpretation of the brief. Section 9 raises the consequence for small changes, which needs a decision before the first prototype.

### 6.2 Base-ten money

The single currency, coins, is an integer. There is no premium currency. No floats in any gameplay path. Prices, income and costs are whole numbers in the base unit, and any display formatting happens in GDScript. Money is kept in 64-bit integers so large towers do not overflow.

### 6.3 Core loop

1. Residents arrive through the lobby, pulled by demand from homes and jobs.
2. Residents ride the elevator to their floor. Elevator speed and queue length set how many trips each floor gets in a day.
3. Shops and offices produce income when staffed and stocked.
4. Residents spend coins in shops and gain or lose satisfaction.
5. The player builds, upgrades, restocks and staffs. Every action emits an event.
6. Rules react to events and change the tower's state.

### 6.4 Resident satisfaction

Each resident has a satisfaction value from 0 to 100, stored at the quantised scale. Inputs:

- Home quality (furniture amenity score, from 0 to 100).
- Commute time (elevator wait, quantised).
- Nearby amenities.
- Job match and pay.
- Recent events (shop closed, tower upgraded, a neighbour complained).

Satisfaction feeds back into rent, spending, and whether the resident stays. A resident below a threshold may leave, and that leaves a vacancy the player must fill.

### 6.5 Shops, restocking and demand

Each shop has stock from 0 to 100 and a demand value from 0 to 100. Demand rises with resident density nearby and with the shop's variety. Stock falls with sales and is restored by restocking. A shop that runs out of stock loses income and resident satisfaction, which mirrors the restock loop of the reference game.

### 6.6 Elevator

The elevator is a queue with a speed tier from 1 to 10 and a capacity. Each day it completes a fixed number of trips, set by its speed tier. Upgrades raise speed and capacity. Waiting residents count toward a congestion value, and congestion feeds back into satisfaction.

### 6.7 Reactive rules

All reactions are data-driven. A rule has a trigger event, a condition, and a set of effects:

- Trigger: for example "shop opened", "floor restocked", "elevator upgraded", "resident left".
- Condition: for example "nearby residents above 30" or "satisfaction below 40".
- Effects: for example "demand +10 on adjacent shops" or "satisfaction -10 for residents on that floor".

Rules live in data files, so designers can add reactions without touching C#. The rule engine evaluates events in a fixed order each day, so the outcome is deterministic and testable.

### 6.8 Time and pacing

The world advances only when the player ends the day. Nothing simulates while the app is closed. Each day resolves in a fixed order: events, rules, elevator trips, resident moves, income and satisfaction. The elevator animation is presentation only and does not change the outcome. Saves store the current day and the full state, so a player resumes exactly where they stopped.

### 6.9 Hive mind

Residents are members of one shared, hidden neural network, the hive. The hive is a small integer network that learns continuously as the player plays. Its behaviour shows in the tower. It has no interface of its own.

**Scope.** The hive makes the choices that the player would otherwise leave to the tower's own rules:

- which shop a resident uses,
- which job a resident takes, and which office it staffs,
- whether a resident stays or leaves,
- which floor a new resident moves into when there is a choice.

The resident core is not learned. Satisfaction, the arrival and departure thresholds, rent, and income stay rule-driven, as in sections 6.4 and 6.5. The hive reads these values and acts within them.

**Structure.** The network is fixed-shape and integer-only. Its size and layer count are set in `data/hive/`. Inputs are per-resident values on the 0 to 100 scale: own satisfaction, commute, congestion, job state, nearby stock and demand, and the hive's mean satisfaction. Outputs are 0 to 100 scores, quantised as in section 6.1 when read. No floats appear anywhere in the network.

**Learning.** The hive learns once per day, after satisfaction is updated. The reward is the day-over-day change in collective satisfaction plus income, clamped to a fixed range. Each weight moves by an integer step scaled by the learning rate in data. Updates run in a fixed order over residents and weights, so a run stays reproducible.

**Day order.** The hive decides after rules and before resident moves. It learns after satisfaction. Section 6.8's order is otherwise unchanged.

**Determinism and saves.** The network weights are part of the canonical state hash and of every save. The same seed and command list still give the same hash on the same day, including after learning. A save written mid-learning must resume to an identical hash.

**Visibility.** The hive is hidden from the player. Its effects show only through behaviour. Its weights and decisions are exposed read-only in the debug overlay (section 7.5), so designers can see why residents act as they do. No release build exposes them.

**Open point.** Whether the hive also controls tower-level levers, such as restock priority or elevator upgrade timing, is not yet decided. The scope above covers resident choices only.

## 7. Architecture

### 7.1 Layers

- **Front-end (GDScript):** scenes, UI, input mapping, animation, camera, sound, and presentation of state. It renders what the simulation reports. It holds no authoritative game state.
- **Back-end (C#):** the simulation core. It owns the tower state, residents, economy, rule engine, day scheduler, save and load.
- **Boundary:** a single C# facade node, `SimCore`, that GDScript calls. Everything crosses this boundary through it.

### 7.2 Boundary design

- GDScript sends commands such as `PlaceFurniture`, `StaffOffice`, `RestockShop`, `UpgradeElevator`. Each command returns an accepted or rejected result with a reason code.
- C# sends events back through a Godot signal, batched once per day, so there is one crossing per day rather than one per entity.
- State snapshots are compact arrays or dictionaries, not per-object calls. The front-end requests a snapshot when it needs one, such as when a floor is opened.
- No inheritance across the boundary. Shared data crosses as plain values.

### 7.3 Persistence

A save file is a versioned, base-ten integer record. Versioned migrations let the format change safely. Saves are written atomically, with a backup of the previous save.

### 7.4 Testing

- Simulation tests in C# with a standard .NET test framework, run headless. Rule outcomes, quantisation, economy balance and day resolution are tested without Godot running.
- Front-end tests in GDScript using a GDScript unit testing addon.
- A determinism test: the same seed and command list must produce the same tower after the same number of days.

### 7.5 Debug mode

Debug mode is switched on by a build flag and is off in every release build. It is compiled out, not merely hidden. In C#, the debug code sits behind a conditional compilation symbol (for example `TALLYHOLD_DEBUG`). In GDScript, debug scenes and tools check a custom feature tag set on a debug export preset, and the debug scenes are excluded from release export presets. A CI job builds a release and fails if any debug symbol, scene or tool file appears in the output.

The purpose is to let contributors and LLM assistants see what the simulation is doing and to reproduce or repair a save file. The debug mode has three parts.

- **Diagnostics (read-only).** Current day and a state hash, the resident list with slot indices and satisfaction, shop stock and demand, the elevator queue, the rule firing log for each day, and the event log. A second hash is kept per day so two runs can be compared and the first day that diverges can be found.
- **Save editing.** A save can be loaded, edited through a typed schema, and written back. Each write keeps a backup of the previous save. Edits go through the same validation as the simulation: integers only, values in the 0 to 100 range, the quantisation rule from section 6.1 applied on write, and references checked (floor IDs exist, slot indices fall within the template's variation count). A separate unsafe override can skip validation for testing broken states. Every unsafe write is logged.
- **Replay.** A seed and command list can be run headlessly and the result compared with a saved state.

The interfaces are:

- **Headless CLI.** A .NET command that prints diagnostics and performs save edits as JSON, so an LLM or a script can read and change the state without opening the Godot editor. The JSON carries a schema version so tools can detect changes.
- **In-game overlay.** A GDScript overlay that reads the same JSON through `SimCore`. It shows diagnostics and offers the same edits as the CLI.

No debug interface listens on a network port. Debug tools read and write local files only.

Safeguards:

- The debug build shows a persistent banner, so no one mistakes it for a release build.
- Any save written in debug mode is tagged as edited, and the tag stays in the file.
- The debug flag cannot be set at runtime, so a player cannot turn it on in a release build by editing config files.
- Debug symbols and tools are excluded from release exports, as described above.

### 7.6 Repository and file structure

The project is built mainly by one developer and an LLM agent, so the file structure is designed to be read in small pieces. Every file should be easy to load into one agent context and easy to review as one change.

Rules:

- **One responsibility per file.** A file defines one class, one scene, or one data set.
- **Small files.** Aim for under 300 lines. A file over 400 lines is split.
- **Modules are folders.** Each module has its own folder and a short `MODULE.md` that states its purpose, public interface, and dependencies.
- **Code and data are separate.** Balance numbers, rules, template variations and text live in data files, never in code.
- **No reaching across modules.** The front-end talks to the back-end only through `SimCore`. Front-end modules talk to each other through signals or a single service autoload.
- **The back-end core has no Godot types.** The `Tallyhold.Sim.Core` assembly must not reference Godot. A CI check enforces this, so the core stays testable headlessly.
- **Atomic data files.** Each rule, shop type, and template variation set has its own file.
- **Naming.** GDScript files use snake\_case. C# files match their class name.
- **One module per task.** An agent task changes one module folder and its tests, so each change fits in one review.

Proposed layout:

```
tallyhold/
  godot/                      GDScript front-end project
    scenes/
      main/                   entry scene and app shell
      tower_view/             floor rendering and camera
      floors/                 one scene per floor template
      ui/                     menus, HUD, panels, support link
      debug/                  excluded from release exports
    scripts/
      ui/
      presentation/
      input/                  controller bindings and remapping
      bridge/                 SimCore calls and signal wiring only
    assets/
      sprites/                exported atlases only
      palettes/
    tests/                    GUT tests
  sim/                        C# back-end solution
    Tallyhold.Sim.Core/           pure logic, no Godot types
      Rules/
      Economy/
      Residents/
      Floors/
      Time/                   day resolution
      Persistence/
      Quantise/
    Tallyhold.Sim.Godot/          SimCore facade, the only Godot-facing project
    Tallyhold.Sim.Cli/            headless diagnostics and save editing
    Tallyhold.Sim.Tests/
  data/
    rules/                    one file per rule
    templates/                citizen, furniture, shop, office, home, lobby, amenity
    variations/               one set per template
    balance/
    text/                     localisation strings
  tools/
    asset_export/             Aseprite export scripts
    ci/
  docs/
    brief.md
    modules/                  one MODULE.md per module
```

Repository conventions: commit and pull request attribution follows the developer's house style. Only Claude and Mistral Vibe may be credited as coding agents, and only through their sanctioned trailers.

## 8. Milestones

1. **Spike (2 weeks):** Godot C# project on desktop, `SimCore` facade, one floor, one resident, a day step, and a signal back to GDScript. Measure per-tick crossing cost. Decide on quantisation handling (section 9).
2. **Vertical slice (6 weeks):** lobby, elevator, three floor types, one shop, one office, one home, income, satisfaction, save and load, full controller support.
3. **Systems (8 weeks):** rule engine, restocking, demand, day resolution order, events.
4. **Content (8 weeks):** full template library, all shop types, furniture sets, citizen variants.
5. **Polish and balance (6 weeks):** economy tuning, accessibility audit, performance pass, playtesting with at least five players who use controllers.

These durations assume a small team and need checking against the team's real capacity.

## 9. Decisions and Open Questions

1. **Target platform.** C# in Godot 4 targets desktop well. Mobile is experimental and web is not supported for C# projects. Recommend desktop first, with the simulation core kept free of engine types so a GDScript port is possible later.
2. **Quantisation and small changes.** Under the scale rule, a value above 10 cannot move by a change smaller than 5 without rounding back. For example, a value of 50 with a change of +4 stays at 50. Options: (a) accept coarse steps and tune events to be large; (b) keep a hidden integer accumulator that quantises only when shown and when read by rules; (c) make all changes multiples of 10 above 10. Recommend (b), but this needs a decision, and it affects the rule-engine design. Please confirm the interpretation in 6.1 as well.
3. **Monetisation.** The game is free-to-play with no premium features, no in-game purchases, no ads, and no gated content. The only money links are the developer's support pages: ewancroft.uk/support as the main page, plus GitHub (ewanc26), Liberapay (ewanc26) and Ko-fi (ewancroft). They appear in the main menu and credits and are reachable by controller. Confirm the wording and placement before the vertical slice.
4. **Team and budget.** Assumed to be one developer, one artist, and a part-time contributor. Confirm.
5. **Name and licensing.** The name is Tallyhold. Confirm that no trade marks are in the way before public release. The GitHub repository will be ewanc26/tallyhold.

## 10. Sources

- [Wikipedia, Tiny Tower](https://en.wikipedia.org/wiki/Tiny_Tower)
- [Giant Bomb, Tiny Tower](https://giantbomb.com/wiki/Games/Tiny_Tower)
- [App Store, Tiny Tower listing](https://apps.apple.com/app/id422667065)
- [App Store, Tiny Tower UK reviews](https://apps.apple.com/gb/app/id422667065)
- [Godot docs, cross-language scripting (4.4)](https://docs.godotengine.org/en/4.4/tutorials/scripting/cross_language_scripting.html)
- [Godot docs, cross-language scripting (4.2)](https://docs.godotengine.org/en/4.2/tutorials/scripting/cross_language_scripting.html)
- [Godot docs, C# platform support (4.3, Spanish mirror)](https://docs.godotengine.org/es/4.3/tutorials/scripting/c_sharp/index.html)
- [Godot blog, platform state in C# for Godot 4.2](https://godotengine.org/article/platform-state-in-csharp-for-godot-4-2/)

### Decided

Recorded by the owner. These close the open points raised during the asset and shop work.

6. **Template count.** Seven templates. Shop types are variation sets under the shop template (section 5.4).
7. **Shop balance.** The six shop types added with the asset system copied cafe's numbers. The Milestone 5 balance pass gave each its own profile, held to a 30-day income band, recorded in `data/MODULE.md`.
8. **Variant counts.** Furniture has three palette swaps per style. Office, home, lobby and amenity have four per style. Shops have twelve per type. These are recorded in `data/templates/MODULE.md`.
9. **Citizen draw order.** Draw order is explicit data: `drawOrder` in `data/templates/citizen.json`, drawn from back to front: body, shoes, trousers, shirt, hair, glasses, hat. The body is back-most, and the hat draws last so it sits over the hair. The generator reads this order, and the animation strips follow it too. This replaces the table order in section 5.2, which is wrong for hats.
10. **Source art format.** One PNG per variation under `art/source/<template>/<slot>/<variation name>.png`, at the template's canvas size. Aseprite is not used: the owner cannot buy it, and the build script reads plain PNGs. Section 5.1 describes this.
