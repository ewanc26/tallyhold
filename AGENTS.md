# AGENTS.md

Guidance for AI coding agents working in **tallyhold**.

## Project overview

A 2D pixel-art tower-building civilisation game. The simulation core is C# with no Godot types. The front-end is Godot 4.7 with GDScript, plus one C# facade (`SimCore`) that GDScript calls. Design is in `docs/brief.md`.

- Simulation core: `sim/Tallyhold.Sim.Core` (C#, net11.0)
- Tests: `sim/Tallyhold.Sim.Tests` (xunit, headless)
- Headless CLI: `sim/Tallyhold.Sim.Cli`
- Front-end: `godot/` (GDScript, scenes, the `SimCore` bridge in `godot/scripts/bridge`)
- Data: `data/` (balance and rules, as data files)
- Core guard: `tools/ci/check_core.sh`

## Working rules

- Inspect the README, manifests, CI workflows and nearby code before editing.
- Preserve existing architecture, naming, formatting and error-handling conventions.
- Use project scripts for validation. Never claim checks you did not run.
- Build incrementally, using compile and build caching so only what changed is rebuilt. A failed step never restarts the whole build from scratch: fix that step and resume.
- The core stays integer-only and free of Godot types. `tools/ci/check_core.sh` enforces this.
- Gameplay numbers and rules live in `data/`, never in code.
- GDScript files use snake_case. C# files match their class name.
- Keep changes scoped. Update tests or documentation when behaviour changes.
- Treat generated files, credentials and release metadata as sensitive.

## Validation

```sh
dotnet test sim/Tallyhold.Sim.Tests/Tallyhold.Sim.Tests.csproj
tools/ci/check_core.sh
python3 -I -m unittest discover -s tools/audio_export/tests
godot --headless --path godot --import
godot --headless --path godot -s res://tests/smoke_boundary.gd   # exit 0 = pass
```

On macOS the Godot mono editor cannot find the .NET hostfxr unless `DOTNET_ROOT` is set, so prefix the Godot commands with `DOTNET_ROOT=/usr/local/share/dotnet` (or wherever the official .NET SDK is installed). The same variable is set in `.mcp.json` so the MCP-launched Godot can load `SimCore`.

For a visual review, run the project windowed with `TALLYHOLD_CAPTURE_STATES=1` and optionally `TALLYHOLD_SHOT_DIR`; `scripts/tools/screenshotter.gd` writes one PNG per state. To regenerate the README's menu screenshots, run `godot --path godot -s res://scripts/tools/capture_menus.gd -- --out="$PWD/docs/screenshots"`; it seeds two save slots in its own files and removes them afterwards. Both need a rendering window, so neither can run under `--headless`.

## Godot MCP server

The project ships a project-scoped `.mcp.json` that registers the vendored
`Coding-Solo/godot-mcp` server from `tools/godot-mcp`. It lets an MCP client
launch the Godot editor, run the project, and capture debug output.

- Source: `tools/godot-mcp` (vendored, patched build). `node_modules/` and
  `build/` are gitignored.
- After cloning, build once: `cd tools/godot-mcp && npm install && npm run build`.
- `GODOT_PATH` in `.mcp.json` points at the macOS Godot binary; adjust for
  other platforms. The server is developer tooling and is not used by CI.

<!-- flow:begin -->
## Unified flow (canonical: ewanc26/wolfram, docs/flow.md)

This block is byte-identical in every repo of the stack and is drift-checked by CI. Do not edit a copy; change it by PR to wolfram, then copy it out.

- Branch from main as `<type>/<slug>`. Types: feat fix docs ci chore refactor test perf build ui release (titles and commits also allow revert). Slug: lowercase `a-z 0-9 . _ -`.
- Commit subjects and PR titles are Conventional Commits: `type(scope): summary`. Keep commits focused. Never push an empty commit.
- Agent commits end with the `Co-Authored-By:` and `Claude-Session:` trailers the session supplies. PR descriptions use `.github/PULL_REQUEST_TEMPLATE.md` (What this changes, Verification, Docs) and end with the session link.
- Nothing goes straight to main. Branch, open a PR, wait for green CI, merge the PR with a rebase merge (never squash, never a merge commit). Required checks: `CI gate` and `flow / conventions`.
- A rebase merge lands every commit on main as written, so each commit stands alone: a conventional subject, builds, passes tests. Write review fixes as real conventional commits (`fix(scope): ...`), never "address review".
- Never force-push, so a PR branch is never rebased locally, and never merge main into a PR branch (a merge commit breaks the rebase merge; the flow check fails it). If a PR is behind or conflicted and GitHub can still rebase-merge it cleanly, merge it once CI is green on the current head. Otherwise cut a fresh branch from main, cherry-pick the commits, open a new PR linking the old one, and close the old one with a comment.
- Never merge red. Never force-push. Never skip, disable or delete a test to get green: read the job log, reproduce, fix the root cause, wait, repeat. A red main is fixed before anything else.
- Keep `CHANGELOG.md` current in every PR: a change outside docs/, .github/, test/, tests/ and *.md adds or edits a line under `## [Unreleased]` (Added, Changed, Fixed, Removed, Security), in the owner's voice, linking its PR or issue. A change no user can see says `Changelog: none — <reason>` in the PR body instead. `flow / changelog` enforces both, and that every tag has a section. Never hand-edit a released section; `tools/release.sh prepare` moves Unreleased.
- Update AGENTS.md, README and docs/ in the same PR as the change. AGENTS.md is imperative and exact; README and docs are user-facing prose.
- File issues through the forms in `.github/ISSUE_TEMPLATE/` (bug, enhancement, documentation, refactor, test, chore, parity gap, duplication, needs-owner); blank issues are off and security reports go through the private advisory link in `config.yml`. The forms are canonical in wolfram and drift-checked; only the area options differ per repo, and `python3 tools/repo_sync.py forms apply` writes them.
- Label every issue: exactly one kind (bug, enhancement, documentation, refactor, test, chore, question) and at least one `area: <x>`. The taxonomy is `.github/labels.yml` (canonical in wolfram, drift-checked as `flow / labels and metadata`); add a label there, never ad hoc. Repository description, homepage, topics and features are `.github/repo-metadata.yml`; the owner applies it with `tools/apply-repo-metadata.sh`, because agents cannot write repository metadata.
- State exactly what was verified and where (host, emulator, hardware). Never claim hardware you did not use.
- Releases go through the repo's own release script only, and only after every consumer in the stack has been verified against the change.
- Anything only the owner can supply (credentials, hardware results, money, irreversible actions): file an issue labelled `needs-owner` and move on.
- READMEs and logos follow `docs/house-style.md` (wolfram), checked by `flow / style`.
- No secrets in the repo or its CI. No Vercel. No registry publishing.
<!-- flow:end -->

## Allowed agents

Only **Claude** (Anthropic) and **Mistral** (Mistral AI) may be used as coding agents in this repository. This rule supersedes any earlier agent-attribution guidance in this file. This limit keeps the repository's contributor list clean: every agent credited in a commit trailer appears as a contributor. It governs commit metadata only, so outside contributors may use any tool, as long as their commits credit only the agents listed here.

- Agent-assisted commits must credit only one of those agents:
  - `Co-Authored-By: Claude <noreply@anthropic.com>`
  - `Co-Authored-By: Mistral Vibe <vibe@mistral.ai>`
- Allowed agent footers are `🤖 Generated with [Claude Code](https://claude.com/claude-code)` and `🤖 Generated with [Mistral Vibe](https://mistral.ai)`.
- Do not add `Co-Authored-By:` trailers, `Generated with` footers, author names, or committer identities for any other agent or AI tool.
- Do not credit another agent in commit metadata.
