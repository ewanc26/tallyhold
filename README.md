<p align="center"><img src="docs/logo.svg" alt="Tallyhold" width="420"></p>

<p align="center">
  <a href="https://github.com/ewanc26/tallyhold/actions/workflows/ci.yml"><img src="https://github.com/ewanc26/tallyhold/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <a href="https://github.com/ewanc26/tallyhold/releases"><img src="https://img.shields.io/github/v/release/ewanc26/tallyhold?sort=semver" alt="Latest release"></a>
  <a href="LICENSE"><img src="https://img.shields.io/github/license/ewanc26/tallyhold?label=licence" alt="Licence"></a>
  <a href="https://github.com/sponsors/ewanc26"><img src="https://img.shields.io/github/sponsors/ewanc26" alt="GitHub Sponsors"></a>
</p>

# Tallyhold

A 2D pixel-art tower-building civilisation game. You grow one tall building a floor at a time, and its residents react to what you build. The design is in [docs/brief.md](docs/brief.md).

## What it is and status

Milestone 1 (the spike) is built: one home floor, residents, an elevator, a day step, a data-driven rule engine, and the C#-to-GDScript day signal. Milestone 2 slice A adds shop floors (a cafe and the other shop types, with stock and demand, and restocking) and office floors (jobs, staffing and daily office income). The hidden hive now chooses which nearby shop each resident uses and, when the Staff office action is used, both the office and the unemployed resident to fill its open post. It learns both preferences from each day's reward. Save and load is built, with a main menu and a pause menu, debug save editing and a headless replay harness, and the interface uses a generated pixel-art theme. Not yet built: the full template library beyond the current placeholders, and any final art.

The simulation is C# with no Godot types. The front-end is Godot 4.7 with GDScript, plus one C# facade, `SimCore`, that GDScript calls.

## Requirements

- .NET SDK 11.0 (the projects target `net11.0`)
- Godot 4.7, the .NET (mono) build

## Quick start

```sh
dotnet run --project sim/Tallyhold.Sim.Cli -- --data data --seed 42 --days 10 --place home
```

This prints a seeded tower for ten days as JSON. Add `--save run.json` to keep its final state. Open `godot/` in Godot 4.7 and run the main scene to play the spike with a keyboard or gamepad.

Debug save editing and replay are headless too (the in-game overlay offers the same edits):

```sh
dotnet run --project sim/Tallyhold.Sim.Cli -- --data data --edit user_save.json --patch edit.json
dotnet run --project sim/Tallyhold.Sim.Cli -- --data data --replay replay.json --compare run.json
```

An edit patch is a typed JSON document such as `{"schemaVersion": 1, "coins": 500}`; values are integers and gauges use the 0–100 scale. Each edit keeps the previous file as `.bak`, and `--unsafe` skips the checks for testing broken states and logs every write. A replay document names a decimal `seed` and a command list, and `--compare` or `expectedHashes` names the first day that diverges.

## Screenshots

| | |
| --- | --- |
| ![Main menu](docs/screenshots/main_menu.png) | ![Save slots](docs/screenshots/save_slots.png) |
| ![Pause menu](docs/screenshots/pause_menu.png) | ![Settings](docs/screenshots/settings.png) |

![Controls screen](docs/screenshots/controls.png)

![Credits and support screen](docs/screenshots/credits.png)

## Controls

Every control works with a gamepad alone. The left stick or d-pad moves focus between buttons, and A presses the focused one. The game opens on a main menu with Continue, New tower, Load game, Settings, Controls, Credits and support, and Quit; Continue opens the most recently written slot, and both it and Load game are available once a save exists. In play, Escape or the gamepad B button opens the pause menu, with Resume, Save game, Load game, Settings, Controls, Credits and support, and Main menu, and the sidebar Pause button does the same. Credits and support, from either menu, names who made the game, shows the game version, build type, engine and platform, and opens the developer's support pages (ewancroft.uk/support, GitHub, Liberapay and Ko-fi) from focusable buttons, so every link works with a gamepad. Save game and Load game open a three-slot picker: each slot shows its day, coins and save date, Save game asks before overwriting an occupied slot, and Load game only offers slots that hold a save. Slot 1 is `user://save.json`, and later slots sit beside it, so an older save keeps working. Cancel or Escape at the overwrite prompt returns to the slot list without writing. Delete a save removes a chosen slot and its backup after a confirmation, and Load game is disabled once no save is left. The default actions are: RB ends the day, LB builds a home, Y upgrades the elevator, and Start opens and closes Settings. On the keyboard, the arrow keys move focus, Enter or Space presses, E, H and U match the three actions, and O opens and closes Settings. F11 or the gamepad Back button toggles fullscreen from anywhere, including while Settings is open. The header's Settings button opens a panel with Mute and Vol - / Vol + controls for sound effects, with the current level between them, plus a Reset to defaults button, a Fullscreen toggle, an Integer scaling toggle, and a Reset display action. A display change briefly shows Saved beside the Display heading once it is written. Close, cancel, or the shortcut dismisses it. Reset display returns to a windowed window with fractional scaling at the 1280×720 base size, whatever the current mode or scaling. Mute and volume are saved in `user://settings.cfg` and restored on the next launch. The window size, maximized state, fullscreen mode, and integer-scaling choice are saved in the same file and restored on launch. Display toggles save as soon as the mode settles, a display reset saves immediately, resizes save once they settle, maximizing saves immediately, and fullscreen changes made outside the game save once the transition settles. The interface scales with the window, so it stays readable on large displays and in fullscreen. Integer scaling keeps pixel art crisp at whole-number scales, and while it is on the window cannot shrink below the 1280×720 base size. At sizes that are not whole multiples, it may leave unused space instead of stretching.

Debug builds show a persistent DEBUG BUILD banner, and F3 or the right-stick click toggles a diagnostics and save-editing overlay with the day and state hash, every day's hash, residents, shops and offices, the elevator, the hive weights, rule firings and the event log. Five focusable buttons edit coins, resident satisfaction, shop stock and demand, and elevator speed through the same typed patches as the CLI, keeping the previous file as `.bak`. Every save written in a debug build is tagged `edited`, and the tag stays in the file. The toggle is remappable in Controls; the diagnostics and editor are compiled out of release exports.

The tower runs vertically: floors stack upward above the lobby, with one continuous elevator shaft down the left side. When a day resolves, the car leaves the lobby, visits up to four of the day's floors with a ding and its doors opening at each stop, and returns. The action controls sit in a sidebar, and the tower pane scrolls when the building is taller than the window.

The HUD also includes a data-driven kind picker so any floor or shop type from `data/` can be built from the menu, plus a Restock shop action and a Staff office action that lets the hive choose both an open office and its new resident. When a day resolves, the status line under the tower reports its elevator trips, arrivals, departures and coins earned, so the day-end and income sounds always have a visual equivalent.

The defaults live in `data/input/default_bindings.json`, so changing them needs no code. Settings → Remap controls opens a Controls screen that lists every action's keyboard and gamepad bindings. Select a binding and press a key or button; a duplicate is refused, the new binding is installed and saved at once in `user://settings.cfg`, and the header hints update. Reset controls restores the defaults. Escape or cancel stops listening.

## Layout

- `godot/`: the Godot project (scenes, GDScript UI, the `SimCore` facade in `scripts/bridge`).
- `sim/Tallyhold.Sim.Core/`: the pure C# simulation. No Godot types.
- `sim/Tallyhold.Sim.Tests/`: xunit tests for the core, run headless.
- `sim/Tallyhold.Sim.Cli/`: `tallyhold-cli`, headless diagnostics, save editing and replay, printed as JSON.
- `data/`: balance numbers, shop types, rules and default input bindings, as data files.
- `tools/asset_export/`: the sprite, palette and interface-art generator (Python, standard library).
- `tools/audio_export/`: the sound effect generator, from `data/audio/sfx.json` to `godot/assets/sfx`.
- `tools/ci/`: the core guard script.

## Build and test

```sh
dotnet test sim/Tallyhold.Sim.Tests/Tallyhold.Sim.Tests.csproj
tools/ci/check_core.sh

dotnet build godot/Tallyhold.csproj
godot --headless --path godot --import
godot --headless --path godot -s res://tests/smoke_boundary.gd; echo $?
```

On macOS, prefix the Godot commands with `DOTNET_ROOT=/usr/local/share/dotnet` (or wherever the official .NET SDK is installed) so the mono editor can find the .NET hostfxr and load `SimCore`. The project-scoped MCP server sets this variable in `.mcp.json`.

The smoke test exits 0 on pass and 1 on fail. It also exercises the bindings round trip, the main and pause menus, the save slots, the Controls screen and the overlay's save edits, and prints how long a day takes to cross the boundary.

For the windowed window-state check, which needs a display, run `godot/tests/windowed_state.sh` (set `GODOT` to the Godot executable if it is not on `PATH`). It saves maximized and fullscreen windows in separate processes, verifies each restored state in a fresh process, and exercises the in-game Fullscreen and Integer scaling toggles, including their immediate saves, checks a settled resize saves without closing, checks maximizing saves immediately, checks native fullscreen entry and exit save without Settings, and checks the F11 / Back shortcut enters and leaves fullscreen and saves, with Settings closed and open.

For a visual review, run the project windowed with `TALLYHOLD_CAPTURE_STATES=1` (and `TALLYHOLD_SHOT_DIR` to choose the folder; `/tmp` is the default). It writes the main menu followed by several game states. It needs a rendering window, so it cannot run under `--headless`.

To regenerate the README's menu screenshots, run the windowed capture tool with an output folder. It seeds two save slots in its own files and removes them afterwards, so it never touches the player's saves:

```sh
godot --path godot -s res://scripts/tools/capture_menus.gd -- --out="$PWD/docs/screenshots"
```

The repo ships a project-scoped Godot MCP server under `.mcp.json` (source in `tools/godot-mcp`, built from the patched upstream). Build it once with `cd tools/godot-mcp && npm install && npm run build`; it lets an MCP client launch Godot and capture debug output. It is developer tooling and is not used by CI.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) and [AGENTS.md](AGENTS.md).

## Licence

MIT. See [LICENSE](LICENSE).

## Support

If you enjoy Tallyhold, you can help keep it going:

- Ko-fi: https://ko-fi.com/ewancroft
- GitHub Sponsors: https://github.com/sponsors/ewanc26
- Liberapay: https://liberapay.com/ewanc26/
