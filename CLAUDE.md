# CLAUDE.md: PoB2 Build Wizard

You are working inside a fork of **Path of Building Community (PoE2)**
(`PathOfBuildingCommunity/PathOfBuilding-PoE2`, default branch `dev`, Lua on the SimpleGraphic runtime).
We are adding a new tab called **Build Wizard**. A brand-new player picks **a class (+ ascendancy)**, **one main skill** (from all skills;
any class can use any skill) and their **trade league**,
presses **Generate**, and gets a complete build in the same PoB window. That means every loadout from
Act 1 through endgame, with a passive tree, gems, gear, weapons and jewels for each stage.

Read `docs/PRODUCT_BRIEF.md` for the full product spec. This file covers how to work.
**At the start of every session, load the `project-roadmap` skill and read `docs/PROGRESS.md`.**

---

## Golden rules

1. **PoB's calc engine is the source of truth.** Never write our own DPS/EHP maths. Every generated choice
   (node, mod, jewel, support gem) is scored by applying it to the build and reading PoB's own output
   (`build.calcsTab.mainOutput` / `calcFunc`). If PoB can't model something, flag it. Don't approximate it.
2. **Use PoB's data. Don't invent game data.** Gems, bases, mods, tiers, uniques and the tree come from `src/Data/**`
   and `src/TreeData/**`. Wizard-specific *knowledge* (stage breakpoints, temp-skill rules, stat
   priorities, resist penalties) lives in `src/Data/Wizard/*.lua` as plain tables. Every value gets a
   `-- source:` comment and a `patch = "0.x.y"` field.
3. **Trade league, v1.** Every build assumes trade: gear is limited by item level requirement ≤ the stage's character level, not by
   act drops. Never show or assume prices. **Generated items must be craftable/obtainable.** Rares are built only from mods that can roll on that base at
   that item level, respecting prefix/suffix limits and mod groups (no two mods from the same group).
   Mark them as *targets* ("look for something like this"), not as guaranteed drops.
4. **Hard constraints come before optimisation.** Each stage must meet, in this order:
   attribute/level requirements → elemental res capped (after that stage's penalty) → minimum life/ES
   → spirit budget not exceeded → *then* maximise damage. A build that out-damages but misses res is a failure.
   **Approved change (user, 2026-12-11, #10):** the res cap is a hard constraint for **endgame** stages only. Campaign stages
   put resistance first on their gear as far as that stage's gear allows, and Notes show the real numbers with a warning
   when under the cap (players normally cap in early maps). Attribute requirements stay hard at every stage.
5. **Plan backwards, build forwards.** Solve endgame first; leveling trees are subsets of it. **One main skill for the whole build**, plus
   utility skills only where PoB shows a gain. If it isn't available at level 1, use a **temp skill** with the same
   weapon type and, where possible, the same damage type and tags, so the tree and gear carry over (see `leveling-plan` skill).
6. **New-player first.** Every UI string is plain English. No jargon without a tooltip. Every generated
   choice carries a one-line "why" that goes into PoB's Notes tab.
7. **No assumptions, anywhere.** If something isn't proven by PoB's data, PoB's calc output, or a sourced entry in
   `src/Data/Wizard`, the wizard doesn't use it. **Every** Configuration tab option stays at PoB's default unless something in that stage's loadout provably provides it, with a recorded source
   (see `config-planning`). Unknown game facts become `needs-player` issues, not guesses. Understating is acceptable; overstating is a bug.
   **The one approved exception (user, 2026-12-10, #10):** the campaign quest-reward options (PoB ticks them all by default) are set
   per stage from that stage's campaign progress: rewards not yet reached are unticked, and optional reward choices are picked for the
   build by PoB score. **Any other exception to these rules needs the user's explicit approval first. Ask; don't assume.**
8. **Survive updates.** Only `src/Modules/Wizard/PoBAdapter.lua` may call PoB internals; everything else goes through it.
   Never copy PoB data, read it at runtime. If the adapter self-test fails, the tab disables itself with a message, and PoB must
   keep working. See `upstream-compatibility`.
9. **Don't break existing PoB.** Keep changes additive: a new tab, new modules, new data. Touch core files
   (`Build.lua`, calc modules) only through minimal hooks, and record every core touch in `docs/CORE_TOUCHES.md`
   so upstream merges stay easy.

## Where things go

```
src/Classes/BuildWizardTab.lua        -- the tab UI (ControlHost pattern, like NotesTab/ConfigTab)
src/Modules/Wizard/PoBAdapter.lua     -- THE ONLY file that touches PoB internals (see upstream-compatibility)
src/Modules/Wizard/Planner.lua        -- orchestrates a full generation run
src/Modules/Wizard/TreePather.lua     -- passive tree pathing per stage
src/Modules/Wizard/GemPlanner.lua     -- main/temp skill, supports, spirit/auras
src/Modules/Wizard/GearSolver.lua     -- rare templates, resist solver, weapon scaling
src/Modules/Wizard/JewelSolver.lua    -- jewel sockets + mod selection
src/Modules/Wizard/ConfigPlanner.lua  -- Configuration tab per stage, evidence-based only
src/Modules/Wizard/LoadoutWriter.lua  -- writes tree/skill/item/config sets + links them as loadouts
src/Modules/Wizard/Explain.lua        -- "why" strings → Notes tab
src/Modules/Wizard/Version.lua        -- wizard version (managed by scripts/release.sh)
src/Data/Wizard/*.lua                 -- stages, penalties, temp skills, stat weights (patch-versioned)
spec/Wizard/*_spec.lua                -- busted tests run through HeadlessWrapper
```

## Before you write code, look first

- How tabs are registered and switched: `src/Modules/Build.lua` (viewMode buttons, tab construction, save/load).
- How loadouts link sets: the loadout / BuildSetListControl code in `Build.lua` and `TreeTab`, `SkillsTab`,
  `ItemsTab` and `ConfigTab` set handling. **Check how a loadout ties its four sets together (name matching vs IDs)
  before LoadoutWriter writes anything.**
- How to evaluate a hypothetical change: look at how TreeTab's node power report and ItemsTab's item comparison
  tooltip call `calcFunc` with overrides. Reuse that pattern for scoring.
- Headless testing: `src/HeadlessWrapper.lua` and the existing `spec/` tests.

## Commands

- Run tests: `bash scripts/run-tests.sh` (Phase 0 makes it match PoB's own CI config).
- Run PoB: `./runtime/Path{space}of{space}Building.exe` on Windows, or the platform runtime. The UI can't be
  exercised from this sandbox, so all logic must be testable headless.

## Skills to load

| Task | Skill |
|---|---|
| **Start of every session**, "next phase", "where are we", Git workflow | `project-roadmap` |
| Anything touching PoB internals, tabs, build XML, loadouts | `pob2-codebase` + `upstream-compatibility` |
| PoB/PoE2 updates, upstream-break issues, distribution | `upstream-compatibility` |
| Any game-rule question (gems, spirit, res, defences, scaling) | `poe2-mechanics` |
| Stage breakpoints, temp skills, per-stage loadouts | `leveling-plan` |
| Passive tree pathing | `passive-pathing` |
| Gear, weapons, resist capping | `gear-generation` |
| Jewels | `jewel-planning` |
| Configuration tab (charges, ailments, conditions, enemy profile) | `config-planning` |
| Checking a generated build is valid | `build-validation` |
| Versions, changelog, releases, hotfixes, rollback | `release-management` |
| New game patch / PoB data update | `patch-refresh` |

## Agents

- `poe2-mechanics-expert`: answers and checks game-rule questions. Read-only. Ask it before encoding a rule.
- `pob-lua-engineer`: implements the tab, modules and PoB integration.
- `build-optimizer`: owns the solvers (tree, gear, jewels, gems) and their scoring.
- `leveling-designer`: owns stage definitions, temp-skill tables and the gem unlock timeline.
- `build-validator`: an independent reviewer that generates builds headless and checks them against the
  validation checklist. It never fixes; it reports. Run it before any PR.
- `data-curator`: refreshes `src/Data/Wizard` after a patch and diffs against PoB's own data.
- `new-player-ux-reviewer`: reviews UI copy, flow and Notes output for clarity.

## Definition of done (any feature)

- Busted specs pass, including the golden-build suite (`spec/Wizard/golden_spec.lua`).
- `build-validator` reports zero hard-constraint failures across the reference matrix (every class × 2 skills).
- No new magic numbers in Lua outside `src/Data/Wizard`.
- `CORE_TOUCHES.md` updated if any core file changed.
- Player-visible changes have a bullet under `## [Unreleased]` in `docs/WIZARD_CHANGELOG.md`.
- `LICENSE.md` is never edited or removed; `base64.lua` and bundled fonts are never modified (see `docs/LICENSE_REVIEW.md`).
- Releases happen only through `scripts/release.sh`. Never tag or bump versions by hand.
