# Product Brief: PoB2 Build Wizard

## The problem
Path of Building is powerful, but it assumes you already know how to build: which nodes to path, which
supports to link, how to cap resistances, what to look for on gear, when to swap skills. New PoE2 players
usually know two things: **the class they like** and **the skill they want to play**. Everything between
that and a working endgame character is where they quit or copy a guide blindly.

## The promise
> Pick a class. Pick a skill. Press Generate. Get a build that takes you from Act 1 to endgame,
> inside PoB, with every step explained.

## Users
- **Primary:** players new to PoE2 or to PoB. They can follow instructions but can't make build decisions yet.
- **Secondary:** experienced players who want a fast, sound starting point to tweak.

## Economy mode
**v1 assumes a trade league for every build.** Any item can be bought, so gear is limited by the item's level requirement at
each stage, not by what drops in that act. Self-found (SSF) is a later option (backlog issue). No prices are assumed or shown:
the wizard has no price data, so budget tiers are defined by mod quality, never by currency cost.

## Inputs (the whole wizard UI)
1. **Class**, then **Ascendancy**. "Pick for me" generates the endgame stage once per ascendancy and picks the one PoB scores
   highest, then shows the comparison so the player can see why.
2. **Main skill**: a searchable list of **every** skill gem (any class can use any skill in PoE2). Each is labelled with the weapon
   it needs and its unlock level, and sorted by PoB-scored fit with the chosen ascendancy. Nothing is hidden. Skills PoB can't
   fully calculate are labelled "not supported yet".
3. **League**: the trade league the build is for. Items and uniques are only suggested if they're available there (see gear rules).
4. **Optional preferences**, collapsed by default:
   - Defence style: *Life / Energy Shield / Hybrid / Let the wizard decide*
   - Budget: *Starter / Moderate / Investment* (controls mod tiers and whether uniques are suggested, not prices)
   - Playstyle bias: *Clear speed / Balanced / Bossing*
   - Hardcore toggle (uses the hardcore defence floors the user has decided; see Stages.lua)
5. **Generate** button, plus a progress bar.

## Outputs (written into the current build)
For every **stage** (see the `leveling-plan` skill for the stage list), one **PoB loadout**, which bundles:
- **Passive tree spec**: points allocated for that stage's level, plus ascendancy points if the trial is done.
- **Skill set**: main skill (or temp skill) with supports at that stage's gem tier and support slots, plus **utility skills**
  (curses/debuffs, buffs, auras, a separate boss skill), each included only if PoB shows a measurable gain and it fits the spirit budget.
  Movement skills follow the user's decision on the utility-skills issue.
- **Item set**: target items per slot, including weapon(s), with resistances capped for that stage's penalty.
- **Config set**: enemy profile from PoB's own presets for that stage. Every other option, without exception, stays at PoB's default unless something
  in that stage's loadout (an allocated passive or ascendancy node, a socketed gem, an equipped item or jewel) provably provides it,
  e.g. a power-charge generator node. Chance-based effects under 100% stay off. See `config-planning`.
- **Jewels**: from the stage where jewel sockets on the tree become worth pathing to.

Plus:
- A **Notes** page, written for a new player: a stage-by-stage checklist ("At level 12: swap to X, take
  these 4 nodes, look for boots with movement speed + fire res").
- A **trade shopping list** per stage: for each slot, the base type and the stats to search for on the trade site, in priority order,
  with minimum values. Stat wording matches the item mod text so players can copy it into trade filters.
- A **"What these numbers assume"** list per stage, naming the source of every enabled config option.
- A **summary card** in the wizard tab: DPS, life/ES, res, and spirit for each stage, with green/amber/red health checks.

## Non-goals (v1)
- Live trade search or price checking. The wizard has no price data. (v2 could build a trade query from the target item.)
- Self-found (SSF) mode. v1 is trade-only; SSF is a backlog item.
- Optimising for one specific boss or for ladder-level DPS. We aim for *sound and comfortable*, not *min-maxed*.
- Supporting every niche mechanic. Unsupported skills get a clear "not supported yet" label.
- Modifying the PoE game client in any way. This is a planner.

## How generation works (high level)
**Plan backwards, build forwards.** The endgame stage is solved first, so every earlier stage heads toward it.
```
inputs
  → resolve skill: weapon type, damage type, tags, unlock level
  → choose temp skill (if main unlocks later)
  → choose ascendancy (if "pick for me")
  → derive scaling profile: which stats increase damage for this skill (from tags + PoB modifiers)
  → solve ENDGAME first: full tree, gems, gear profile, jewels, config  (the target)
  → leveling trees backwards: each earlier stage = best affordable part of the endgame tree for its points,
      plus clearly flagged temporary leveling nodes
  → for each stage, in order (gems, gear, jewels, config filled forwards):
        gems    → supports and spirit skills available at this stage
        tree    → path toward profile targets with this stage's point count
        gear    → weapon first, then armour/jewellery; solve res cap, then attributes, then damage
        jewels  → if sockets are allocated
        config  → enable only conditions with proven sources; re-score if changed
        validate→ hard constraints; repair loop (max N iterations)
        explain → notes
  → write loadouts, select the first one, refresh UI
```
Continuity matters. Stage *n+1*'s tree must be a **superset** of stage *n*'s, minus at most a small, flagged
respec, so a player never has to unlearn the build.

## Quality bar
- Every reference build (each class × 2 representative skills) passes validation at every stage.
- Resistances are capped at every stage, after penalties. This is non-negotiable.
- Generation finishes in under 20 seconds on a mid-range PC. Show progress and allow cancel.
- An experienced player reviewing a generated build should say "that's reasonable", not "that's broken".

## Phased roadmap
| Phase | Scope | Exit criteria |
|---|---|---|
| 0. Spike | Adapter + headless harness: allocate nodes, add a gem, read DPS/EHP; write and link two loadouts; reload. | Specs green; loadouts reload in PoB. |
| 1. **Vertical slice** | Wizard tab + **one class and one skill end to end**: crude gems, tree, gear (res capped) and config for **Act 1 + Endgame**. | Pressing Generate gives a complete, validator-clean two-loadout build you could try in game. |
| 2. Gems + temp skill (widen) | All classes and skills, all stages: gem timeline, temp skill, supports, utility skills, spirit, config planner. | Every stage has a valid skill set across the matrix. |
| 3. Tree pather (deepen) | Endgame-first backwards pathing, weapon-set policy, refund/gold notes. | Point counts correct; supersets hold; quality reviewed. |
| 4. Gear + res solver (deepen) | Trade rules, league availability, weapon progression, all slots, shopping list. | Res capped at all stages for the full matrix. |
| 5. Jewels | Socket pathing + jewel mods. | Jewels add net value or aren't pathed. |
| 6. Explain + polish | Notes, shopping list, health card, UX review. | UX reviewer sign-off; new-player test run. |
| 7. Patch pipeline | `patch-refresh` workflow, golden-build regression. | A data refresh needs no Lua changes. |

## Risks
- **Upstream churn.** PoB2 changes fast. Mitigate by keeping core touches minimal and rebasing often.
- **Game patches.** Penalties, gem tiers and the tree change. Mitigate with patch-versioned data and golden tests.
- **Calc gaps.** Some skills aren't fully modelled in PoB. Mitigate by reading PoB's own unsupported flags and
  labelling those skills in the picker.
- **Search cost.** Brute-force scoring is slow. Mitigate with greedy and beam search, cached base outputs, and
  incremental scoring via PoB's override pattern.
