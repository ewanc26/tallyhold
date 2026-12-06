# Changelog

All notable changes to Tallyhold. Versions follow [Semantic Versioning](https://semver.org/)
(pre-1.0: minor bumps for features, patch bumps for fixes and polish).
`tools/release.sh` reads the section for a version out of this file to build
the GitHub release notes, so keep the `## [x.y.z] - date` headings exact.

## [Unreleased]

### Added

- An env-gated screenshot harness captures twelve game states for visual review. ([#42](https://github.com/ewanc26/tallyhold/pull/42))
- A hidden hive network decides whether residents below the leave threshold stay, and learns once a day from satisfaction and income. The hive has no interface yet, and saves now carry its weights (save format version 2; version 1 saves still load). ([#29](https://github.com/ewanc26/tallyhold/pull/29))
- Sound effects for the buttons, a rejected command, a built floor, the day's income and elevator trips, and save and load. They are generated from `data/audio/sfx.json` the same way as the art. ([#30](https://github.com/ewanc26/tallyhold/pull/31))
- Build office and Build cafe buttons, a data-driven build-kind picker for all floor and shop types, plus Restock shop and Staff office actions, so the shop and office commands are reachable from the HUD. ([#32](https://github.com/ewanc26/tallyhold/pull/32))
- Save game and Load game buttons. Each save keeps the previous one as a backup, and a load from the backup says so. ([#25](https://github.com/ewanc26/tallyhold/pull/25))
- The lobby car animates: it closes its doors, runs once per elevator trip and opens them. Parks show their fountain, residents with a job walk, and a Build park button is in the action row. ([#18](https://github.com/ewanc26/tallyhold/pull/18))
- A park amenity floor, placed like any other floor, with a placeholder cost. ([#17](https://github.com/ewanc26/tallyhold/pull/17))
- Citizens play an idle animation in their floor panel, from the generated clip index. ([#16](https://github.com/ewanc26/tallyhold/pull/16))

### Changed

- The tower view stacks floors vertically above the lobby, with one continuous elevator shaft on the left and the car at lobby level; the controls move to a sidebar and the tower scrolls as it grows. ([#42](https://github.com/ewanc26/tallyhold/pull/42))
- Bakery, bookshop, clothing, electronics, florist and pharmacy have their own demand, restock and price numbers instead of the cafe's. Each earns within half to twice the cafe over 30 days, so none is a trap or dominates. ([#26](https://github.com/ewanc26/tallyhold/pull/26))
- Shopfronts have a width per shop type (cafe and electronics 3 cells, bakery and pharmacy 2, clothing and bookshop 4, florist 3), and the lobby lift car is redrawn larger with a floor display, doors and a button panel. ([#14](https://github.com/ewanc26/tallyhold/pull/14))
- Placeholder art: the home mirror, gym machines, park fountain, round plants and lobby car are redrawn as clear objects. ([#12](https://github.com/ewanc26/tallyhold/pull/12))
- Placeholder sprites are drawn pixel art now: each citizen, furniture, shop and room variant reads as its object, not a coloured bar, and each shop type has its own sign and goods. ([#11](https://github.com/ewanc26/tallyhold/pull/11))

### Fixed

- Shorts and sandals follow each citizen's skin tone; before, they showed one fixed skin colour. ([#23](https://github.com/ewanc26/tallyhold/pull/23))
- Citizen layers draw in a data-driven order, so hats sit over hair. ([#10](https://github.com/ewanc26/tallyhold/pull/10))

### Added

- Animations for citizens (idle and walk), the lobby elevator (doors open and close, car moving) and the amenity fountain (water), defined as data in `data/animations/` and exported as frame strips with an index. ([#15](https://github.com/ewanc26/tallyhold/pull/15))
- The Milestone 1 spike: a C# simulation core with base-ten quantisation and a data-driven rule engine, a Godot front-end whose `SimCore` facade emits one `DayResolved` signal per day, a headless CLI, and a boundary smoke test. Shipped with the repository's shared flow: CI gate, flow checks, dependabot, licence, contributing guide and house-style README. ([#1](https://github.com/ewanc26/tallyhold/pull/1))
- Shop and office floors with stock, demand, restocking and staffing. ([#4](https://github.com/ewanc26/tallyhold/pull/4))
- Full gamepad navigation with explicit focus neighbours, data-driven default bindings and hold-to-confirm controls. ([#7](https://github.com/ewanc26/tallyhold/pull/7))
- Template and variation data with placeholder sprite atlases from a stdlib generator, and six new shop types (bakery, clothing, electronics, pharmacy, bookshop, florist). ([#8](https://github.com/ewanc26/tallyhold/pull/8))
- Citizens have a skin tone: a body slot draws the face, neck and arms in one of six skin tones, and the glasses are three rows tall. ([#13](https://github.com/ewanc26/tallyhold/pull/13))
