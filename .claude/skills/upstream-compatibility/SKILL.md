---
name: upstream-compatibility
description: How the Build Wizard stays compatible when PoB2 or PoE2 updates, covering the single adapter layer, contract tests, the daily upstream watch, graceful degradation, data-driven game knowledge and distribution/updater concerns. Use when touching anything that calls PoB internals, when an upstream-break issue appears, or when planning releases and distribution.
---

# Upstream compatibility

Goal: **a PoB or PoE2 update never breaks PoB for the user, and rarely breaks the wizard. When it does, we find out
automatically within 24 hours, and the fix lives in one file.**

## Three kinds of update, three defences
| Update | What changes | Defence |
|---|---|---|
| **PoB code** (new release / dev commits) | Function names, tab internals, loadout code, calc API | Adapter layer + contract tests + daily upstream watch |
| **PoB game data** (new gems, bases, mods, tree) | Data files under `src/Data`, `src/TreeData` | We never copy data; we read PoB's at runtime, so new data flows in automatically. The reference-integrity spec catches renamed or removed ids |
| **PoE2 game patch** (rules, penalties, stages) | Things PoB doesn't encode | Patch-versioned `src/Data/Wizard` + `patch-refresh` workflow. No game numbers in Lua |

## Rule 1: one adapter, the only door into PoB
`src/Modules/Wizard/PoBAdapter.lua` is the **only** wizard file allowed to call PoB internals (Build, tabs, calc functions,
item/gem construction, loadout sets, modifier database, config options). Every other wizard module calls the adapter's small,
stable API, for example:
```lua
Adapter.NewStageLoadout(build, title)        Adapter.AllocateNodes(spec, nodeIds)
Adapter.AddSkillGroup(skillSet, gems)        Adapter.EquipItem(itemSet, slot, itemText)
Adapter.WhatIf(build, override) -> output    Adapter.RelevantConfigOptions(build)
Adapter.ModifierSources(build, query)        Adapter.SetConfig(configSet, option, value)
Adapter.PoBVersion()                         Adapter.SelfTest() -> ok, problems
```
When PoB changes, **only the adapter changes**. A pull request that calls PoB internals from any other wizard file is rejected
(a spec greps for it, see below).

## Rule 2: contract tests pin what we rely on
`spec/Wizard/adapter_contract_spec.lua` exercises every adapter function against real PoB in headless mode: create loadouts,
allocate nodes, add gems, equip items, run a what-if, read modifier sources, set config, save and reload. If upstream changes
something we depend on, **this spec fails first, with a precise message**, before any user sees a problem.
Also: `spec/Wizard/boundary_spec.lua` fails if any file under `src/Modules/Wizard/` other than `PoBAdapter.lua` references PoB
internals (tab objects, calc modules and so on, by pattern list).

## Rule 3: never break PoB (graceful degradation)
- On startup the Wizard tab runs `Adapter.SelfTest()`. If it fails, the tab shows a plain message: *"The Build Wizard needs an
  update for this version of Path of Building. Your builds and PoB are unaffected."* Generate is disabled, and the problems are
  logged.
- All wizard entry points are wrapped in `pcall`. A wizard error shows a message in the tab and never crashes PoB or corrupts a build.
- Loading a build saved by a newer or older wizard: unknown wizard XML is kept untouched, never deleted.
- The wizard never edits upstream files at runtime.

## Rule 4: tiny footprint in core files
Every core-file change is logged in `docs/CORE_TOUCHES.md` and kept to the minimum, ideally a single registration hook in
`Build.lua`. Fewer touches mean fewer merge conflicts on every update.

## Rule 5: daily upstream watch (automatic)
`.github/workflows/upstream-watch.yml` runs daily (and on demand):
1. Fetches upstream `dev` and merges it into a temporary `sync/upstream-YYYYMMDD` branch from `build-wizard`.
2. Runs the full test suite (`scripts/run-tests.sh`), including contract, boundary and reference-integrity specs.
3. **Clean merge and green tests:** opens (or updates) a PR "Sync with upstream PoB" for the user to approve.
4. **Conflict or red tests:** opens an issue labelled `upstream-break` with the failing output.
At the next session, `project-roadmap` treats open `upstream-break` issues as **top priority**, ahead of phase work.
Fix in the adapter (or `CORE_TOUCHES` hook), then release a patch version noting the PoB version now supported.

Scheduled workflows are **off by default in forks**. The user must enable Actions once in the fork's Actions tab.

## Rule 6: record what we've tested against
`Version.lua` holds `testedPoB = "<version>"`. The release script refuses to release if the contract spec hasn't passed against
the current upstream merge-base. Release notes state the PoB version tested.

## Distribution and the PoB updater (decide before sharing with anyone)
PoB has a built-in updater that pulls from the official project. A plain fork given to players could be **overwritten by the first
update**. Before distributing, investigate how PoB's update check and manifest work (issue "Distribution: investigate PoB
updater"), check `docs/LICENSE_REVIEW.md` (licence reviewed 2026-12-10: MIT; keep LICENSE.md, never modify base64.lua, call it unofficial; re-check if upstream LICENSE.md changes), then choose with the user:
1. **Contribute upstream** (best for long-term compatibility). Upstream maintains it with every release. Needs maintainer buy-in;
   ask them early.
2. **Own release channel.** Point the fork's update source at the fork's releases, and re-release after every upstream release
   (the upstream watch makes this routine). The user then carries the maintenance.
3. **Personal use only** until 1 or 2 is decided. Never tell players to drop files into an official PoB install.
Don't assume any of these. Record the decision on the issue.

## When an update lands: checklist
- [ ] Upstream watch PR or `upstream-break` issue reviewed
- [ ] Contract, boundary and reference-integrity specs green
- [ ] Golden-build diffs reviewed (data changes are expected to move numbers)
- [ ] If it was a PoE2 patch: `patch-refresh` run, `gamePatch` bumped
- [ ] Patch release with "Compatibility: tested with PoB x.y.z / PoE2 a.b"
