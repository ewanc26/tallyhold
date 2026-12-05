# Tallyhold

A 2D pixel-art tower-building civilisation game. Godot 4 front-end in GDScript, simulation core in C#. The design is in [docs/brief.md](docs/brief.md).

## Layout

- `godot/` — Godot project (scenes, GDScript UI, the `SimCore` C# facade in `scripts/bridge`).
- `sim/Tallyhold.Sim.Core/` — pure C# simulation. No Godot types.
- `sim/Tallyhold.Sim.Tests/` — xunit tests for the core, run headless.
- `sim/Tallyhold.Sim.Cli/` — `tallyhold-cli`, headless diagnostics that print state as JSON.
- `data/` — balance numbers and rules, as data files. The core reads them; the game never hard-codes them.
- `tools/ci/` — core guard script.

## Build and test

```sh
dotnet test sim/Tallyhold.Sim.Tests
tools/ci/check_core.sh
dotnet run --project sim/Tallyhold.Sim.Cli -- --data data --seed 42 --days 10 --place home

# Godot: import once, then run the boundary smoke test. Check the exit code.
godot --headless --path godot --import
godot --headless --path godot -s res://tests/smoke_boundary.gd; echo $?
```

## Status

Milestone 1 (spike): one home floor, residents, elevator, day step, rule engine, and the C#-to-GDScript day signal. Not yet built: save and load, debug mode, the full template library, and the remaining floor types.
