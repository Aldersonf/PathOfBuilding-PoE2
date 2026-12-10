---
name: pob2-codebase
description: How the PathOfBuilding-PoE2 Lua codebase is structured and how the Build Wizard plugs into it. Use for adding the tab, reading or writing tree/skill/item/config sets, linking loadouts, scoring changes with the calc engine, or running headless tests.
---

# PoB2 codebase guide

> Everything below is implemented **inside `PoBAdapter.lua` only** (see `upstream-compatibility`). Other wizard modules call the adapter.

PoB2 is Lua (LuaJIT) on the SimpleGraphic runtime. **Always confirm a function's current signature by
reading the file.** Upstream changes often. The names below are anchors to look up, not guarantees.

## Map
| Area | Where | What to learn there |
|---|---|---|
| Build container | `src/Modules/Build.lua` | Tab construction, `viewMode` switching, save/load XML sections, loadout dropdown + management |
| Tabs | `src/Classes/*Tab.lua` | `TreeTab`, `SkillsTab`, `ItemsTab`, `ConfigTab`, `CalcsTab`, `NotesTab`, `ImportTab` |
| UI controls | `src/Classes/*Control.lua` | `ButtonControl`, `DropDownControl`, `EditControl`, `ListControl`, `ControlHost` |
| Calc pipeline | `src/Modules/Calcs.lua`, `CalcSetup`, `CalcPerform`, `CalcOffence`, `CalcDefence` | How output is produced; `getMiscCalculator`-style helpers for "what if" |
| Mod parsing | `src/Modules/ModParser.lua` | Turns mod text into modifiers; use it to check a generated mod line is understood |
| Game data | `src/Data/` (Gems, Skills/, Bases/, ModItem*, ModJewel*, Uniques/) | Never duplicate this; query it |
| Tree data | `src/TreeData/<version>/` | Nodes, groups, ascendancies, jewel sockets, class start nodes |
| Headless | `src/HeadlessWrapper.lua` | Load PoB without UI; the base for all our tests |
| Tests | `spec/` | busted; copy existing build-loading patterns |

## Adding the Wizard tab
1. Create `src/Classes/BuildWizardTab.lua` following `NotesTab`/`ConfigTab`: `newClass("BuildWizardTab", "ControlHost", "Control", function(self, build) ... end)`,
   with `Draw`, `Load(xml)`, `Save(xml)`.
2. In `Build.lua`, construct it alongside the other tabs, add a view-mode button, and add its `Draw` branch.
   Log this in `docs/CORE_TOUCHES.md`.
3. Persist wizard inputs (class, ascendancy, skill, prefs, generator version) in its own XML section so
   "Regenerate" works after reload.

## Loadouts
A loadout bundles one **tree spec**, one **skill set**, one **item set** and one **config set**.

**How it actually works (verified #1, upstream `dev` @ 8909711e5):**
- **Loadouts are never saved.** No loadout object is in the XML. `buildMode:SyncLoadouts()` (`Build.lua` ~L637) rebuilds
  `self.loadoutsList` from set **titles** every time. It's triggered on load, on set create/copy/rename, and from the dropdown's "Sync".
- **Rule 1, exact name match:** a tree spec titled `X` is a loadout if an item set, a skill set and a config set are
  all titled exactly `X`. A kind with **only one set** counts as a match for every loadout (the `oneItem`/`oneSkill`/`oneConfig` shortcut).
- **Rule 2, link ids:** titles may carry `{id}` or `{a,b}` (alphanumeric + comma only). A tree `Foo {1}` links to any
  item/skill/config set whose title carries `{1}`. The loadout is named `Foo {1}`.
- `buildMode:GetLoadoutByName(name)` → `{specId, itemSetId, skillSetId, configSetId}`. First title match wins.
  `buildMode:SetActiveLoadout(loadout)` switches all four (it returns early if `specId` is nil).
- `GetSpecList()` prefixes `[<version>] ` to specs **not** on `latestTreeVersion`, so such a spec never name-matches.
- "New loadout" = `buildMode:NewLoadout(name)` (`Build.lua` ~L779): a new `PassiveSpec(latestTreeVersion)` plus
  `itemsTab:NewItemSet`, `skillsTab:NewSkillSet` and `configTab:NewConfigSet`, all with the same title, then sync and activate.
  `CopyLoadout(from, to)` copies all four. Both set `modFlag`.

- **Proven by `spec/Wizard/spike_spec.lua` (#3):** two adapter-built loadouts survive `SaveDB` → reload with tree, class,
  ascendancy, gems, items and Life identical.
- Class/ascendancy are **per tree spec** (each `<Spec>` carries `classId`/`ascendClassId`).
- **Build-wide, not per loadout:** `characterLevel` and `mainSocketGroup` (`<Build>` attributes, `Build.lua` ~L1180).
  With `characterLevelAutoMode` on (the default), `EstimatePlayerProgress` (`Build.lua` ~L1025) re-estimates the level
  from the active tree's points on the next UI frame. Headless, run a frame (`runCallback("OnFrame")`) after switching
  before trusting level-dependent output. LoadoutWriter must keep the main skill at the **same group index in every stage**.
- A new build already has a `Default` loadout (tree "Default", item set "Default", untitled skill/config set 1).

`LoadoutWriter` must:
- Create each stage with `buildMode:NewLoadout(name)` (or `CopyLoadout` to carry the previous stage forward), through the adapter.
- Use **unique plain titles with no `{}`**, since braces switch to link-id mode. Titles must be unique across the build,
  including the user's own sets (first match wins). Always use `latestTreeVersion`.
- After creating loadouts, assert `GetLoadoutByName(name)` returns all four ids (none nil). A build with a single
  set of one kind would otherwise silently share it.
- Name stages so they sort in order: `01 Act 1 (Lv 1-12)`, `02 Act 2 …`, `08 Endgame`.
- Not touch the user's existing sets. Generation writes into a fresh build, or after a confirm dialog that
  replaces only wizard-owned sets (tag them, e.g. a `wizard="1"` attribute or title prefix).

## Scoring a hypothetical change
**Verified #2 (upstream `dev` @ 8909711e5):**
- `calcs.getMiscCalculator(build)` (`Modules/Calcs.lua` ~L91) runs one base pass and returns `calcFunc, baseOutput`.
  `calcFunc(override, useFullDPS, fastCalcOptions, skipEHP)` returns a fresh output table and **never mutates the build**.
- `build.calcsTab:GetMiscCalculator()` (capital G, `CalcsTab.lua` ~L789) returns the **cached** pair made at the end of
  `CalcsTab:BuildOutput()`. It goes stale after any real change. The UI refreshes it when `build.buildFlag` is set
  and the next frame runs (`Build.lua` ~L1387). Headless there are no frames, so after mutating the build, call
  `calcs.getMiscCalculator(build)` again (or `calcsTab:BuildOutput()`), not the cached getter.
- Override keys (`---@class CalcOverride` in `Calcs.lua` ~L73): `addNodes`/`removeNodes` (sets keyed by node object),
  `spec`, `repSlotName`+`repItem` (item swap; `repItem=nil` = empty slot), `repRune` (not in the annotation; see
  `ItemsTab.lua` ~L297), `toggleFlask`, `toggleCharm`, `conditions`, `extraJewelFuncs`, `weaponSet`, `mainSocketGroup`,
  `skipWeaponSetContexts`.
- Same patterns as PoB: node power is `calcFunc({ addNodes = { [node] = true } }, useFullDPS)` (`CalcsTab.lua` ~L658).
  An item compare is `calcFunc({ repSlotName = slot, repItem = item })` (`ItemsTab.lua` ~L2604).
- `useFullDPS = true` adds `FullDPS`/`SkillDPS` only if the build has skills flagged for Full DPS. Otherwise read the
  main skill's `TotalDPS`/`CombinedDPS`. For speed in hot loops, `fastCalcOptions` reuses a cached env (as the gem dropdown sort does).
- **Gems have no override key.** Gem scoring mutates the socket group in place and calls `calcFunc()` with no override,
  as `GemSelectControl.lua` ~L329/580 does. Do that in the adapter and restore the group afterwards.

```lua
local calcFunc, baseOut = Adapter.Calculator(build)   -- wraps calcs.getMiscCalculator
local out = calcFunc({ addNodes = { [node] = true } })
local gain = Score(out) - Score(baseOut)
```
Make one calculator per solver step and reuse it. Never call full `BuildOutput` inside inner loops.

## Creating items
Items are built from text in PoB's item format (Rarity, name, base, implicits, explicits). Generate that text, then
construct with `new("Item", text)` and check that every mod line parsed (no unparsed or red lines) before
equipping. The weapon goes in `Weapon 1`. Check how weapon-swap slots are named before using them.

## Gems
Skill groups live in the skill set's socket groups. Find how `SkillsTab` adds a group and gems (gem data id,
level, quality, enabled) and how the main socket group is chosen for calcs. Set the main skill group explicitly.

## Headless test pattern
```lua
-- spec/Wizard/smoke_spec.lua
describe("wizard", function()
  before_each(function() newBuild() end)   -- helper from HeadlessWrapper / existing specs
  it("generates stage loadouts", function()
    local plan = Planner.Generate(build, { class="Witch", ascendancy=..., skill=... })
    assert.is_true(#plan.stages >= 6)
  end)
end)
```

## Gotchas
- After mutating sets, trigger the build's rebuild flag (look for `buildFlag` / `modFlag`) or the UI shows stale numbers.
- Tree spec point counts include quest-reward points. Respect the stage's available points, not character level.
- Never block the UI thread for long. Run generation as a coroutine and yield between stages so the progress bar draws.
