---
name: gear-generation
description: How the wizard generates weapons and target rare/unique items per stage, including the resistance-capping solver, attribute fixing and damage/defence scaling. Use when working on GearSolver.lua, item templates or the shopping list.
---

# Gear generation

## Economy: trade (v1)
Every build assumes a **trade league**: any item can be bought.
- **Stage limit = level requirement.** An item is valid for a stage only if its level requirement (from PoB, including mods that
  raise it) is ≤ that stage's `charLevel`, and its attribute requirements are met by that loadout. Don't use "what drops in this act".
- **Mod tiers** are limited by the item level needed to roll them *and* by the resulting level requirement ≤ `charLevel`.
- **Budget tier = mod quality, never price.** There is no price data, so never state or imply a cost.
- **Uniques** are allowed in Moderate/Investment tiers if PoB parses them fully and their level requirement fits. Every unique still
  comes with a **rare fallback** in the shopping list (same must-have stats), because availability and price aren't known.
- **League availability:** suggest a unique or a league-specific mod only if PoB's data shows it's available in the player's chosen
  league (confirm how PoB records league or source metadata on uniques and mods). If availability can't be proven, don't suggest it
  as the item; use the rare fallback and note "may be league-specific".
- SSF mode is out of scope for v1. Don't add drop-based logic.

## Order of operations (per stage)
1. **Weapon(s)** for the profile (biggest lever for attacks, +levels for spells and minions).
2. **Armour slots** (helm, body, gloves, boots, shield/offhand). Choose bases matching the defence style and the
   item level available.
3. **Jewellery** (amulet, rings, belt): the flexible slots for res, attributes and damage.
4. **Resist solver**, then **attribute solver**, then **fill remaining affixes** by the scaling profile.
   Never pick an affix whose value depends on a config condition the build doesn't supply (see `config-planning`).
   Gear can *add* sources (e.g. a charge generator); the config planner picks those up on its pass.
5. Optional **uniques** by budget tier, from a curated list in `src/Data/Wizard/Uniques.lua` (only items PoB parses fully).

## Realistic rares
- Use PoB's mod data for the base's item class: respect item level → mod tier, prefix/suffix limits, mod groups, and the stage's
  level requirement limit (trade rule above).
- Budget tier controls mod tiers: Starter uses mid tiers, Moderate uses high, Investment uses top plus crafted/runes etc.
- Cap affixes per item below the maximum on Starter (e.g. 4 of 6) so items are actually findable.
- Output item text, construct `Item`, assert there are no unparsed mod lines.

## Resist solver
Need per element `need[e] = max(0, cap[e] - penalty(stage) - bonus(stage) - tree[e] - other[e])`, plus chaos target.
Capacity: each item has suffix slots. Resist mods are suffixes, and some bases or implicits give res.
Approach (small search space, so be exact):
- Treat it as an integer allocation: assign resist suffixes (single or dual/tri-res where they exist) to free suffix
  slots, each with a max roll at the stage's tier.
- Objective: meet all needs while **using the fewest slots in high-value slots** (weapon suffixes for attacks are
  valuable; rings/belt/boots are cheap). Use per-slot opportunity costs taken from the profile.
- Implementation: greedy by "res per opportunity cost" plus a repair pass, or a tiny DFS/branch-and-bound (≤ 10 items
  × 3 suffixes is small). Over-cap by `resBuffer` (data, e.g. +10%) on the final endgame stage only.
- If infeasible, first check whether tree res nodes fix it (call back to TreePather), then relax damage suffixes.
  Never output a stage with uncapped res. Fail loudly instead.

## Attribute solver
Sum requirements for gems and gear at the stage. Cover shortfalls with tree attributes first if cheap, else with
jewellery affixes. Re-run the resist check after.

## Weapon scaling over stages
Each stage picks the best base the player can realistically have at that item level, with the profile's top
local mods. Notes explain the upgrade: "Upgrade your bow when you find one with higher physical damage. Aim for
at least X DPS on the weapon tooltip." Show the weapon's own DPS as the metric new players compare.

## Trade shopping list output
Per slot: base type (or "any [type]"), max level requirement (= stage `charLevel`), then 3–5 stats in priority order with minimum
values, worded exactly as PoB's mod text so they can be typed into trade site stat filters. Mark the **must-have** stats, usually the res
assigned to that slot. Uniques are listed with their rare fallback. Never show prices.
