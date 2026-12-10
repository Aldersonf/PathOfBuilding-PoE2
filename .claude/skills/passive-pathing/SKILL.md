---
name: passive-pathing
description: Algorithm and rules for generating passive tree and ascendancy allocations per stage, with continuity between stages. Use when working on TreePather.lua or debugging odd tree output.
---

# Passive pathing

## Inputs
Class start node, ascendancy, stage point budget, the previous stage's allocation, the scaling profile, defence
style, and stage needs (res shortfall, attribute shortfall, spirit, defence floor).

## Plan backwards, build forwards
1. **Solve the endgame stage first** with the full point budget (greedy plus look-ahead below). This is the **target tree**.
2. **Work backwards** through the stages. Each earlier stage's tree is the best-scoring **connected subset of the target tree**
   that fits that stage's points, ordered so early stages take what helps most at that level (scored with that stage's gems,
   gear and config).
3. **Leveling-only nodes** (e.g. damage for the temp skill's type) may be added to early stages only if they beat the target-tree
   nodes at that stage. They're flagged `refundAt = <stage>` and counted against `maxRespecPoints`.
4. **Verify forwards:** stage n ⊆ stage n+1 apart from flagged refunds. If it fails, drop the offending leveling node.

## Algorithm for the target tree (greedy plus look-ahead)
1. **Targets:** collect notables and keystones relevant to the profile, defence style and attributes. Score
   each target cluster (a notable plus its small nodes) via PoB override: Δscore per point spent, where
   travel nodes count as cost.
2. **Path cost:** shortest path (BFS/Dijkstra over tree adjacency, cost 1 per unallocated node) from the current
   allocation to each target. Value per point = Δscore / pathCost.
3. **Greedy with look-ahead:** take the best value-per-point cluster. Use beam width 3–5 over the next two picks so
   a valuable notable behind an expensive path isn't ignored forever.
4. **Constraint pass:** if attributes are short for gems or gear, or res is short and the tree has cheap res
   nodes, buy them first. Constraints beat damage.
5. **Ascendancy:** allocate in the order that benefits the profile at the current level. Choose the ascendancy
   path once (at the first trial) and keep it.
6. **Continuity:** start each stage from the previous allocation. Only refund leveling-only nodes flagged
   during earlier stages (e.g. temp-skill damage nodes of a different type).

## Score function
`Score = damageWeight * normalise(DPS) + defenceWeight * normalise(EHP)` with weights from the playstyle bias and
stage (early campaign leans damage, endgame leans defence). Normalise against the stage baseline so neither term dominates.
Return 0 contribution for anything PoB marks unsupported. Score with the stage's **current evidence-based config**:
nodes that only help under conditions the build doesn't supply score 0. The pather never changes config itself.

## Weapon set passive points
PoE2 lets some passive points be assigned to a specific weapon set. **Phase 3, step 1: confirm in PoB's tree code how weapon-set
allocation is represented** (record it in `pob2-codebase`). Policy until the user decides otherwise:
- Builds that use one weapon set allocate all points normally (no weapon-set-specific points).
- Builds whose skills need two weapon sets: allocate weapon-set points only through PoB's own representation, scored per set.
- Never assume the in-game allocation. If PoB can't represent it, don't use it, and say so in Notes.

## Respec cost
Every flagged refund appears in Notes with the stage where it happens. Show the gold cost **only** if it comes from a sourced
data entry (`src/Data/Wizard/Respec.lua` with patch + source). Otherwise just show the count of nodes to refund. Prefer target-tree
nodes over leveling nodes when scores are close (tie-break), to minimise refunds.

## Jewel sockets
Socket nodes are pathing targets valued by the **expected** jewel contribution at that stage (ask JewelSolver for
an estimate). Path to them only if the value per point beats the alternatives.

## Tests
- Point count equals the budget at every stage.
- Allocation is connected and legal (use PoB's own validation).
- Superset rule holds within `maxRespecPoints`.
- Deterministic: same inputs give the same tree (seeded tie-breaks).
