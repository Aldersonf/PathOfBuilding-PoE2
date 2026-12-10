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
**Before writing, read how `Build.lua` resolves a loadout from its four sets** (matching titles or IDs) and how the
"Manage loadouts" list creates them. `LoadoutWriter` must:
- Create the four sets per stage using the same mechanism the "New loadout" action uses. Call that code path
  rather than re-implementing it where possible.
- Name stages so they sort in order: `01 Act 1 (Lv 1-12)`, `02 Act 2 …`, `08 Endgame`.
- Not touch the user's existing sets. Generation writes into a fresh build, or after a confirm dialog that
  replaces only wizard-owned sets (tag them, e.g. a `wizard="1"` attribute or title prefix).

## Scoring a hypothetical change
Look at how TreeTab's power report and ItemsTab's comparison tooltips evaluate "with vs. without". They build
an override (added/removed nodes, swapped item) and call a calculator that returns output without mutating
the build. Reuse that:
```lua
local calc, baseOut = build.calcsTab:getMiscCalculator()   -- confirm name/signature in CalcsTab.lua
local out = calc({ addNodes = { [node] = true } })         -- or repSlotName/repItem for items
local gain = Score(out) - Score(baseOut)
```
Cache `baseOut` per solver step. Never call full `BuildOutput` inside inner loops.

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
