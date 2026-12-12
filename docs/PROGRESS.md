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

## Open questions for the user
<!-- anything Claude needs a human (PoE2 player) judgement on -->
- Phase 1: reuse or remove the "Default" loadout every new build has?

## Checkpoint 2026-12-12 (resume here)
- Upstream published "1.0 Export" (#2725) after 0.25.0: gems 971 -> 1248 (the missing gems and supports). Our work is rebased onto upstream/dev on LOCAL+pushed scratch branches `try-export` (build-wizard rebased) and `try-export-p2` (phase-2-gems rebased). NOT yet force-pushed onto `build-wizard` / `phase-2-gems`. Backups: `backup/build-wizard-pre-export`, `backup/phase-2-pre-export`.
- Fixed on try-export-p2: earlier-stage ascendancy picks now limited to the endgame tree (Planner.lua). generate_spec subset test passes.
- Open: generate_spec 'Act 2 (level 32)' gets PoB auto level 31 on the new tree (a passive point unspent or counted differently). Diagnostic spec saved at $TEMP/dbg_spec.lua; it prints budget/used/level per stage to spec/Wizard/out/dbg.txt.
- Next: 1) fix the Act 2 level mismatch, 2) run full suite, 3) ask the user to approve the force-push of build-wizard and phase-2-gems, 4) re-run the 16-pair matrix on the new gems, 5) check new gems/supports show in the Wizard tab (coming-soon labels), 6) then #16.
- Waiting on the user: #13, #14, #24, #49, #50, #53.
