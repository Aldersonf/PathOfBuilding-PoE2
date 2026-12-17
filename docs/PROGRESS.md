# Build Wizard progress

Offline summary only. **The full record is GitHub Issues on your fork:** milestones per phase, plus the pinned "Project log" issue.
Claude updates this file at the end of every session (see the `project-roadmap` skill).
Status values: todo · in progress · done

| Phase | Status | Branch | Version | Notes |
|---|---|---|---|---|
| Setup | done | build-wizard | - | Fork default branch is build-wizard; Actions enabled |
| 0. Spike: headless loadout round-trip | done | phase-0-spike | 0.1.0 | Released 2026-12-10, tested with PoB 0.24.0; user confirmed loadouts in PoB |
| 1. Vertical slice: one class + skill end to end | done | phase-1-slice | 0.2.0 | Released 2026-12-11: Sorceress/Stormweaver/Spark, Act 1 + Endgame; user confirmed in PoB |
| 2. Gems + temp skill | in progress | phase-2-gems | 0.3.0 (planned) | #15, #18, #20, #21, #48 done (#23 blocked on PoB): 6 stages, spirit, temp skills, all classes and skills, pick-for-me. Reference matrix (16 pairs) clean on PoB 0.25.0 / 1.0 tree |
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
- 2026-12-11 - Normal item bases only (no Runeforged etc.) - user decision (#10)
- 2026-12-11 - Res cap hard at endgame only; campaign puts res first and the Notes warn - user decision, CLAUDE.md rule 4 (#10)
- 2026-12-11 - Act 1 magic items, endgame rares - user decision (#10)
- 2026-12-11 - Endgame solved per defence style (life, energy shield), best kept - local optimum seen against poe.ninja references (#10)
- 2026-12-11 - Every reached quest reward is taken, choices always set - user requirement (#10)
- 2026-12-11 - Support gem tier limited by area level (Stages.supportTiers) - user table (#21)
- 2026-12-11 - Stages Act 1-4, Interludes, Endgame; support sockets 2/3/4/4/5; rares from Act 2 - user decisions (#18)
- 2026-12-11 - Stage area level = highest quest area per act in PoB data, not WorldAreas - WorldAreas has stray entries; understates by 1 (#18)
- 2026-12-11 - Any class and any damage/minion skill is supported; buffs, auras and heralds are not main skills - user decision (Phase 2 widening)
- 2026-12-11 - #23 closed as blocked: PoB parses no charge generators, so those config options stay default - user decision
- 2026-12-11 - #19 scaling profile deferred to Phase 3 - user decision
- 2026-12-11 - Synced build-wizard onto PoB 0.25.0 (1.0 tree), force-pushed - user approved
- 2026-12-11 - Main skill usable from the character level of gem level = its Tier (PoB data); temp skill before that - trade: any uncut gem can be bought (#20)

- 2026-12-17 - Phase 2 branch rebased onto build-wizard after the 0.26.0 merge instead of merged - the two histories were separate copies of the same wizard files, so a merge gave add/add conflicts everywhere - user approved the force-push (#54)
- 2026-12-17 - Acts 5 and 6 replace the Interludes: 60/65 area level, 4/4 ascendancy points, 4/4 sockets, -40%/-50% res; PoB's Act 5 and Act 6 quests ignored for every stage except two Act 5 rewards kept at their 1.0 levels (Cisterns 5% life at 55, Blighted Crypt +40 Spirit at 58, from the user's list), area-level spec check skipped for the new acts - user decisions (#47, #55)

## Open questions for the user
<!-- anything Claude needs a human (PoE2 player) judgement on -->
- Phase 1: reuse or remove the "Default" loadout every new build has?

## Checkpoint 2026-12-17 (resume here)
- Done: merged upstream dev (PoB 0.26.0) into `build-wizard` (only CLAUDE.md conflicted; kept ours) and pushed (#54, closed). The Phase 2 work, which had been on the 0.25 1.0 Export base, was rebased onto it and pushed to `phase-2-gems` (force-with-lease). Wizard specs 57 pass / 0 fail. The 0.25-based scratch branches are gone locally; backups: `backup/phase-2-pre-export`, `backup/try-export-p2-pre-0.26`. `origin/try-export` and `origin/try-export-p2` still exist and can be deleted.
- In progress: #52 (weapon type flips between stages). Endgame weapon types are now passed to earlier stages (Planner, GearSolver, Adapter.WeaponTypes, spec/Wizard/weapon_type_spec.lua); uncommitted when this was written.
- Not done: full `../spec` suite on 0.26.0; "tested with PoB" lines still say 0.25.0 (#45); 16-pair matrix re-run; #16.
- Waiting on the user: #13, #14, #24, #49, #50, #53.
