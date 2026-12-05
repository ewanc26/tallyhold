# Changelog

All notable changes to Tallyhold. Versions follow [Semantic Versioning](https://semver.org/)
(pre-1.0: minor bumps for features, patch bumps for fixes and polish).
`tools/release.sh` reads the section for a version out of this file to build
the GitHub release notes, so keep the `## [x.y.z] - date` headings exact.

## [Unreleased]

### Added

- Milestone 1 spike: a pure C# simulation core with base-ten quantisation, a data-driven rule engine, a fixed-order day resolver and a seeded determinism check.
- A Godot front-end with a `SimCore` facade that emits one `DayResolved` signal per day, default controller bindings and a headless boundary smoke test.
- A headless CLI that prints tower state as JSON with a `schemaVersion`.
