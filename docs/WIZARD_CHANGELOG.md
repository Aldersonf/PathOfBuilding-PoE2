# Build Wizard changelog

All notable changes to the Build Wizard. Format: [Keep a Changelog](https://keepachangelog.com), versioning: [SemVer](https://semver.org).
Tags are `wizard-vX.Y.Z` so they never clash with PoB's own `vX.Y.Z` releases.

## [Unreleased]
- New **Wizard** tab (button next to Compare): pick class, ascendancy, main skill (every skill gem, with its tier and weapon) and trade league (fetched from the trade site, newest first). Choices are saved with the build.
- **Generate** builds Sorceress / Stormweaver with Spark: an Act 1 setup and an Endgame setup (loadouts), each with its own passive tree, gems, gear and quest rewards.
- The Notes tab starts with what to do first and explains every choice in plain English.
- Act 1 gear is magic (blue) items; Endgame gear is rare (yellow) items with resistances at the maximum. Gear is a shopping list of normal item bases, planned for the lowest roll of every stat.
- The Endgame is tried with both life and energy shield, and the stronger version is kept.
- Every quest reward the stage has reached is taken, including reward choices.
- Generating takes a few minutes; Path of Building looks frozen until it's done.

## [0.1.0] - 2026-12-10
Milestone: **Phase 0 - Spike**

### Added
- P0: run-tests.sh matching PoB CI + enable upstream-watch workflow (#5)
- P0: PoBAdapter + self-test + contract and boundary specs (#4)
- P0: Headless spike spec - 2 loadouts, save, reload (#3)
- P0: Find the calc-override API for what-if scoring (#2)
- P0: Find how Build.lua links tree/skill/item/config sets into a loadout (#1)

