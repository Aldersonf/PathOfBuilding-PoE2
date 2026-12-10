---
name: leveling-plan
description: Defines the stages (Act 1 to endgame) that become PoB loadouts, the gem unlock timeline, and how to pick a temporary skill when the main skill unlocks later. Use when editing Stages.lua or TempSkills.lua, or the stage loop in Planner.
---

# Leveling plan

## Stages = loadouts
Stages are data (`src/Data/Wizard/Stages.lua`). Each stage specifies:
```lua
{
  id = "act2", title = "02 Act 2", patch = "0.5.x", source = "...",
  charLevel = 22, passivePoints = 23,   -- include quest points expected by then
  ascendancyPoints = 2,                 -- after first trial, else 0
  maxGemTier = 8, supportSlots = 3,     -- what the player can realistically have
  itemLevel = 25,                       -- max item level used for mod tiers; trade: also capped by charLevel requirement
  uniquesAllowed = "starter",
  resPenalty = 0,  resBonus = 0,        -- elemental, applied to all three
  spirit = 30,                          -- expected from quests by this point
  configPreset = "campaign_boss",       -- must name a PoB preset; see config-planning
  defenceFloor = nil,                   -- user decision; nil = not enforced (validator WARNs)
}
```
Suggested stage list (tune in data, not code): Act 1, Act 2, Act 3, Act 4, Interludes, Early maps,
Mid maps, Endgame. Use real current thresholds. The `data-curator` agent maintains them after each patch.

## Continuity rules
- The tree at stage *n+1* is a superset of stage *n*. Allow at most `maxRespecPoints` (data, default 4)
  refunded per stage, and only for leveling-only nodes. List them in Notes ("Refund these 3 nodes at level 40").
- Gear can change freely, but a weapon *type* change is only allowed at the temp→main skill swap.
- The main skill group stays the "main" socket group in every loadout, so the PoB sidebar always shows the right DPS.

## Temp skill selection
Trigger: `mainSkill.unlockStage > firstStage`. Pick a temp skill per early stage by scoring every gem
available at that stage:
1. **Hard:** usable with the *same weapon type* as the main skill. If that's impossible, choose a weapon
   that the temp skill and an early weapon base share, and flag the swap.
2. Prefer the same **damage type**, so tree and gear investment carries over (weight high).
3. Prefer the same **delivery** (projectile/area/melee/minion/spell).
4. Prefer skills that share support gems with the main skill, so supports can be moved.
5. Tie-break by PoB-calculated DPS at that stage.
Keep `src/Data/Wizard/TempSkills.lua` as an **override/allow list** (curated "known good" pairings and banned
picks), not the primary logic. Algorithmic choice with a curated override survives patches better.

At the swap stage, Notes must say exactly: "At level X, cut [Main Skill] from an uncut gem (tier Y), move
supports A and B onto it, and remove [Temp Skill]."

## Gem timeline
For each stage produce: main or temp skill, supports (best N by perturbation scoring among those available and tag-compatible),
then **utility skills**:
- **Curses/debuffs, buffs, auras, heralds, meta gems:** included only if adding them gives a measurable PoB gain (DPS or EHP) for
  that stage **and** they fit in the remaining spirit. Rank by gain per spirit. Record the gain in Notes ("adds 18% damage").
  Their effects reach config only through the `config-planning` rules (e.g. the curse must be in the skill set).
- **Separate boss skill:** only if PoB shows a single-target gain over the main skill against the stage's boss preset by at least
  the user-decided margin (data, `utility.bossSkillMinGain`, no default). Otherwise none.
- **Movement skill:** follows the user's decision on the "Decide utility-skill policy" issue. Until it's decided, none is added.
- Utility skills must be usable with the build's weapon set(s).
Record when each support becomes available, so Notes can say "pick up X when you find it".
