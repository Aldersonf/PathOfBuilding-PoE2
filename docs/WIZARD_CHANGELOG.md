# Build Wizard changelog

All notable changes to the Build Wizard. Format: [Keep a Changelog](https://keepachangelog.com), versioning: [SemVer](https://semver.org).
Tags are `wizard-vX.Y.Z` so they never clash with PoB's own `vX.Y.Z` releases.

## [Unreleased]
- Generate now makes seven loadouts: Acts 1 to 6 and Endgame (PoE2 1.0 replaced the Interludes with Acts 5 and 6), each with the resistance penalty, ascendancy points, support sockets and support gem tiers of that point in the campaign. (#18, #47)
- No stage reserves more spirit than the character has. (#21)
- If your main skill needs a higher character level than a stage has, that stage uses a temporary skill with the same weapon and the closest damage type (e.g. Frostbolt before Comet), and the Notes say when to switch. (#20)
- Every class and ascendancy can now be generated, with any skill that deals damage itself, including minion skills. Buffs, auras and heralds are marked "utility skill, not a main skill". (#48)
- New ascendancy choice "Pick for me": the wizard builds the endgame with each ascendancy and keeps the one Path of Building rates best. (#15)
- Each stage's Notes end with "What these numbers assume". (#22)
- Fixed: attack skills (bows, maces, talismans and so on) got no support gems and a defence-only passive tree, because those were chosen before a weapon was equipped.
- Act 5 now counts the two 1.0 quest rewards PoB can model (5% increased maximum life from the Cisterns, +40 Spirit from Blighted Crypt). The other Act 5 and Act 6 rewards (weapon-set passive points) are left out until Path of Building knows the 1.0 quests, so those stages are slightly understated. (#47, #55)
- Clearer Notes: "Start here" now says at which character level to switch from the temporary skill, the Notes explain resistances, support gems, the resistance penalty and the Configuration tab, and a failed Generate says how to remove the loadouts it already made (loadout dropdown, "Manage").
- The Notes say how many of a stage's passive points come from quest rewards that the game may only let you spend on weapon-set nodes (not confirmed yet). (#26)
- Fixed: Runeforged item bases could still be suggested, although gear uses normal bases only.
- Fixed: the weapon type no longer changes between stages (for example two-hand mace in Act 1, one-hand mace in Act 3). Every stage now uses the weapon type of the endgame build. (#52)

## [0.2.0] - 2026-12-11
Milestone: **Phase 1 - Vertical slice**

### Added
- P1: Act 1 stage as subset of endgame tree (+ temp skill if needed) (#11)
- P1: Crude endgame solve for the slice (tree, supports, gear + res, config) (#10)
- P1: Wizard tab - pickers (all skills, labelled), league, Generate, persistence (#9)

### Notes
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

