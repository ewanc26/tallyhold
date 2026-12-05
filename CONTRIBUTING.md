# Contributing to Tallyhold

A 2D pixel-art tower-building civilisation game. Godot 4.7 with GDScript, and a C# simulation core.

## Project context

- Primary languages: C# (simulation core, facade) and GDScript (front-end)
- Default branch: main
- Design: [docs/brief.md](docs/brief.md)

## Before submitting changes

- Read the README, the brief and `AGENTS.md` before choosing commands.
- Run the checks listed under Build and test in the README. Report exactly what you ran.
- Branch as `type/slug`, for example `feat/muted-words`. Types: `feat fix docs ci chore refactor test perf build ui release`.
- Write commit subjects and PR titles as Conventional Commits: `type(scope): summary`.
- Keep commits small. Each commit must build and pass its tests on its own, because merges are rebase merges.
- Open a pull request against `main`, and fill in the three sections of the template. Wait for `CI gate`, `flow / conventions` and `flow / style` to pass.
- Keep `CHANGELOG.md` current under `## [Unreleased]`, unless the change is invisible to players.

## Flow

The shared flow (branch names, commit subjects, rebase merges, the changelog and labels) is maintained in [ewanc26/wolfram](https://github.com/ewanc26/wolfram), and [AGENTS.md](AGENTS.md) carries a copy. Change it there first, then copy it here.
