# Build Wizard progress

Offline summary only. **The full record is GitHub Issues on your fork:** milestones per phase, plus the pinned "Project log" issue.
Claude updates this file at the end of every session (see the `project-roadmap` skill).
Status values: todo · in progress · done

| Phase | Status | Branch | Version | Notes |
|---|---|---|---|---|
| Setup | done | build-wizard | - | Fork default branch is build-wizard; Actions enabled |
| 0. Spike: headless loadout round-trip | done | phase-0-spike | 0.1.0 | Released 2026-12-10, tested with PoB 0.24.0; user confirmed loadouts in PoB |
| 1. Vertical slice: one class + skill end to end | todo | phase-1-slice | 0.2.0 (planned) |  |
| 2. Gems + temp skill | todo | phase-2-gems | 0.3.0 (planned) |  |
| 3. Tree pathing | todo | phase-3-tree | 0.4.0 (planned) |  |
| 4. Gear + resist solver | todo | phase-4-gear | 0.5.0 (planned) |  |
| 5. Jewels | todo | phase-5-jewels | 0.6.0 (planned) |  |
| 6. Notes + polish | todo | phase-6-polish | 0.7.0 (planned) |  |
| 7. Patch pipeline | todo | phase-7-patch | 0.8.0 (planned) |  |

## Decisions log
<!-- date - decision - why -->
- 2026-12-10 - LoadoutWriter creates stages with buildMode:NewLoadout using unique brace-free titles - PoB links a loadout's four sets by exact title, nothing is stored (#1)
- 2026-12-10 - Scoring goes through a fresh calcs.getMiscCalculator per solver step - the cached calcsTab copy only refreshes on a UI frame (#2)
- 2026-12-10 - AddSkillGroup builds groups like ImportTab, not PasteSocketGroup - PasteSocketGroup reads the user's clipboard (#4)
- 2026-12-10 - Main skill stays at the same socket-group index in every stage - mainSocketGroup and character level are build-wide (#3)
- 2026-12-10 - run-tests.sh runs wizard specs by default; PoB's System specs only on demand - upstream CI is red on its own (#5)

## Open questions for the user
<!-- anything Claude needs a human (PoE2 player) judgement on -->
- Phase 1: which class + skill pair is the vertical slice? (#8)
- Phase 1: reuse or remove the "Default" loadout every new build has?
