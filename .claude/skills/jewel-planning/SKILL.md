---
name: jewel-planning
description: How the wizard decides which jewel sockets to path to and what jewels to put in them, including uniques by budget. Use when working on JewelSolver.lua or jewel data.
---

# Jewel planning

## When jewels appear
From the stage where `itemLevel` and expected loot make jewels realistic (data flag `jewelsFrom` in Stages.lua).
Before that, jewel sockets are not path targets.

## Socket choice
TreePather asks `JewelSolver.EstimateValue(stage, socketNode)`. The estimate is the score of the best generated jewel
for that socket, minus the value of the points spent pathing there versus the best alternative cluster.
Remember sockets that sit inside a target cluster: they come almost free.

## Jewel generation
- Use PoB's jewel mod data (`ModJewel*`) for the jewel base types available in the current patch.
- Pick mods by the scaling profile. Allow **one defensive or res mod per jewel** if the res solver is tight. Jewels
  are a relief valve for res and attributes, which frees gear suffixes for damage.
- Respect prefix/suffix and mod-group rules, the same as gear.
- Uniques (radius/conversion jewels, etc.) come only from a curated list with a short "why". Keep budget gating.

## Interaction with the gear solver
Run gear → jewels → re-solve gear once. If jewels covered some res or attributes, let gear trade that suffix for
damage. Stop after two passes to keep it deterministic and fast.

## Explanation
Notes: "Socket a jewel here (highlighted). Look for: % increased [damage type] damage, % increased attack speed,
+fire res if your fire res is short."
