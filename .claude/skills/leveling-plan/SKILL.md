---
name: leveling-plan
description: Defines the stages (Act 1 to endgame) that become PoB loadouts, the gem unlock timeline, and how to pick a temporary skill when the main skill unlocks later. Use when editing Stages.lua or TempSkills.lua, or the stage loop in Planner.
---

# Leveling plan

## Stages = loadouts
Stages are data (`src/Data/Wizard/Stages.lua`). **Only the wizard's own choices are stored, each with a source.**
Campaign-timed game facts come from PoB's data, so PoB data updates (e.g. PoE2 1.0: no Interludes, Acts 5-6) flow in
(decided on #10, 2026-12-10):
```lua
{
  id = "act1", name = "Act 1",
  areaLevel = 15,          -- highest area level of the act (sourced). Quest rewards reached = PoB QuestRewards with AreaLevel <= this
  charLevel = nil,         -- campaign stages: areaLevel + overLevel (top-level field, user decision: 2). Set explicitly for endgame (90)
  penaltyAct = "Act 1",    -- names the entry of PoB's Config option resistancePenalty ("Act 1 (0%)" ... "Endgame (-60%)")
  ascendancyPoints = 0,    -- sourced (trials)
  supportSockets = 2,      -- user decision: 2 at Act 1, 5 at endgame (bought Perfect Jeweller's Orb)
}
```
**Not stored, read from PoB:** resistance penalty and max res, quest resistances, spirit and life (Config quest-reward options,
which the wizard sets per stage: the one approved rule-7 exception), passive points (level − 1 + `questPoints` of reached
quests, as `Build.lua` counts them), gem level limits (skill data `levelRequirement`).
Optional quest rewards (lists in Config, e.g. Act 4 tests) are chosen for the build by PoB score, each with a "why".
Stage list: one stage per act from PoB's act data, plus maps and endgame. Never hard-code an act list.

## Continuity rules
- The tree at stage *n+1* is a superset of stage *n*. Allow at most `maxRespecPoints` (data; a design choice still to be decided with the user, not set yet)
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
