# Build Wizard changelog

All notable changes to the Build Wizard. Format: [Keep a Changelog](https://keepachangelog.com), versioning: [SemVer](https://semver.org).
Tags are `wizard-vX.Y.Z` so they never clash with PoB's own `vX.Y.Z` releases.

## [Unreleased]
- New **Wizard** tab (button next to Compare): pick class, ascendancy, main skill (every skill gem, with its tier and weapon) and trade league (fetched from the trade site, newest first). Choices are saved with the build.
- **Generate** works for Sorceress / Stormweaver with Spark: it adds an Act 1 and an Endgame loadout (passive tree, Spark with supports, target rare gear with resistances capped, quest rewards for that point in the campaign) and explains every choice in the Notes tab. Act 1 gear is magic items (resistance first, as far as they go; Notes warn below the cap, which is normal in the campaign); Endgame gear is rares with resistances capped. Gear uses normal item bases only. The endgame is built twice, around life and around energy shield, and the version PoB scores best is kept; the Notes say how the other one compared. Every quest reward the stage has reached is taken, including reward choices (PoB's best, or any when PoB shows no difference). It takes a minute or two, and Path of Building doesn't respond until it's done.

## [0.1.0] - 2026-12-10
Milestone: **Phase 0 - Spike**

### Added
- P0: run-tests.sh matching PoB CI + enable upstream-watch workflow (#5)
- P0: PoBAdapter + self-test + contract and boundary specs (#4)
- P0: Headless spike spec - 2 loadouts, save, reload (#3)
- P0: Find the calc-override API for what-if scoring (#2)
- P0: Find how Build.lua links tree/skill/item/config sets into a loadout (#1)

