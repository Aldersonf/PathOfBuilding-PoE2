---
name: config-planning
description: Rules for setting EVERY option on PoB's Configuration tab in every generated loadout. An option is changed only when a source that is factually present in that stage's loadout (allocated passive or ascendancy node, socketed gem, equipped item or jewel) provides it. Use whenever writing or changing ConfigPlanner.lua, stage presets, or anything that affects DPS/EHP through config.
---

# Config planning: only what is 100% in the build

## The rule
**Every config option stays at PoB's default (off / 0 / none) unless a source that is factually present in that
stage's loadout provides it. If the build doesn't contain it, it's off.** No probabilities, no "usually", no "most players",
no "it would be up most of the time". Proven, or off.

A source is factually present only if it is one of these, **in this stage's loadout**:
| Source | Counts when |
|---|---|
| **Passive tree node** | Allocated in this stage's tree spec (not a later stage's) |
| **Ascendancy node** | Allocated in this stage's tree spec |
| **Gem** | Socketed and enabled in this stage's skill set, and for supports, actually supporting the skill in question |
| **Item / jewel** | Equipped in this stage's item set (jewels socketed in an *allocated* socket) |
| **The main skill itself** | The skill's own stats in PoB's gem data state it |
| **Enemy profile** | The stage's `configPreset`, mapped to PoB's own preset. Never hand-typed |

Nothing else counts: not a node "nearby on the path", not a later stage's gear, not a flask the player might use, not a party member.

## This applies to every option, not a list
The rule covers **every option PoB shows on the Configuration tab for the loadout**: charges, ailments, curses, exposure,
conditions, buffs, minion settings, stacks, counters, enemy settings, and any option added in future PoB versions. Nothing is
special-cased and nothing is pre-approved. The sections further down are **worked examples** of the same procedure, not the
full scope. If an option isn't covered by an example, run the universal procedure on it exactly the same way.

## Universal procedure (run for every relevant option, every stage)
For each option PoB reports as relevant to this loadout:
1. **Default first.** Start at PoB's default value.
2. **Find what provides it.** Look for a parsed modifier in this loadout that grants, generates, applies or sets the thing the
   option represents.
3. **Check where it comes from.** Its source must be in the table above, in **this stage's** loadout.
4. **Check its own conditions.** Every condition the providing modifier needs must itself be proven by this same procedure
   (and hold against this stage's enemy profile).
5. **Check it's certain.** The effect must be guaranteed, not a chance or an uptime under 100%, unless PoB itself models the
   uptime from present sources.
6. **Set the value the source states.** Numeric options (counts, stacks, percentages) get exactly the value PoB calculates from the
   present sources. Never round up, and never use a typical or maximum value the build doesn't reach.
7. **Record evidence**, or leave it at the default.
Any step that can't be completed means the option stays at default. Where a real player's judgement might change the answer,
also open a `needs-player` issue, but the option stays at default until there's proof in the build.

## How to prove a source (use PoB, not text matching)
1. **Get the relevant options from PoB.** Read `src/Modules/ConfigOptions.lua` and `src/Classes/ConfigTab.lua` and confirm how
   PoB decides which options are relevant to a build. Use that logic. Never hard-code a list of options.
2. **Find the providing modifier in PoB's parsed modifiers.** After calculating the loadout, search the build's modifier
   database for the modifier that grants or generates the thing. PoB records where each modifier came from (tree node,
   item, skill). **Confirm the exact source format in the code** and store it. Matching on node or item text is not proof;
   the parsed modifier is.
3. **Check its conditions.** If the providing modifier itself needs a condition (e.g. "on kill", "while on full life",
   "when you crit"), that condition must also be provable under these same rules for this stage's enemy profile.
   Anything that needs a kill doesn't count on a boss preset.
4. **Record the evidence** (below). No record means the option stays off.

## Worked examples (same procedure, applied to common cases)

### Power / frenzy / endurance charges (and other charge-like stacks)
- **Enable only when** the loadout contains a **generator** whose trigger is met under these rules. The generator can come
  from a passive node, an ascendancy node, a gem or an item; check all four.
- **Count** = the build's maximum charges **as calculated by PoB** for that loadout (base + every max-charge modifier from
  tree, ascendancy, gems and gear), and never higher.
- If the only generator triggers on kill, the count is **0 on boss presets** and the build's max on map-clear presets.
- If the build has a source that *grants* charges directly or sets a minimum (rather than generating them), use exactly what
  that source states.
- Nodes that *increase max charges* without any generator in the build don't count. Max without generation is 0 charges.
- Re-check every stage: a charge node allocated at stage 4 has no effect on stages 1–3.

### Ailments and debuffs on the enemy (bleeding, poisoned, ignited, shocked, chilled, frozen, broken armour, exposure, curses…)
- **Enable only when it's guaranteed:** PoB's calculated chance for the main skill to apply it against the stage's enemy profile
  is 100%, *or* a present source states it always applies (e.g. "always" wording, a curse or exposure skill in the skill set that
  applies it).
- **Anything under 100% stays off.** Don't approximate it as "usually on".
- If the build's damage *is* the ailment (a bleed or ignite build), PoB's ailment calculation already models it. Don't also force
  the "enemy is X" condition unless the guarantee rule above is met.

### Player conditions (full life, low life, recently, stationary/moving, on a skill being used…)
- **Enable only when** a present source makes the condition permanently true in this loadout (e.g. a keystone or reservation that
  sets life to low; a source stating the condition is always met).
- "Recently killed / recently hit / recently used" is **off** unless a present source makes it permanently true.
- Never enable a condition because it's typical play.

### Buffs, auras and persistent effects
- On only if the gem or item providing it is in this loadout and its reservation fits within the stage's spirit.
- Flasks and charms: on only if PoB models their uptime from present sources. Otherwise **off**.

### Enemy profile
Only from the stage's `configPreset` → PoB's own boss/enemy preset. If PoB has no fitting preset, use PoB defaults and open a
`needs-player` issue. Never type numbers in.

### Any other option (including ones not listed here)
Run the universal procedure. On only if a present source proves it; otherwise default.

## Evidence record (required for every non-default option)
```lua
{ option = "usePowerCharges", value = true, count = 3,
  sources = {
    { kind = "tree",  id = 12345, name = "<node name>",  provides = "generator: <PoB mod>" },
    { kind = "item",  slot = "Amulet",                  provides = "+1 max power charges" },
  },
  stage = "act4" }
```
Notes for each stage list these under **"What these numbers assume"**, naming each source:
> Damage assumes: 3 power charges, generated by <node> (tree) with max raised by your amulet.

## Interaction with the solvers
- The **config planner is the only module allowed to change config**, and only by these rules.
- The tree, gear and gem solvers score using the current evidence-based config. A node that only helps under a condition the
  build doesn't provide scores 0.
- The solvers *may* pick a generator (e.g. a charge-generating node). On the config pass, the planner then finds it, proves it and
  switches the option on, and the stage is re-scored. The loop is capped at `maxConfigPasses`.
- If removing a node, gem or item removes the source, regeneration must turn the option off.

## Tests (spec/Wizard/config_spec.lua)
**Generic tests (cover every option, so new options are covered automatically):**
- For every generated loadout in the reference matrix, iterate over **all** config options: each non-default option must have an
  evidence record, and each record's sources must exist in that stage's loadout.
- For every evidence record: remove its source(s), regenerate, and the option returns to default.
- No option's value exceeds what PoB calculates from the present sources.

**Example-specific tests:**
- No generator anywhere means no charges at any stage, even with max-charge nodes allocated.
- A charge generator from a **passive node** enables charges only from the stage where that node is allocated.
- A charge generator from an **item** enables charges only in stages where the item is equipped.
- An on-kill generator gives 0 charges on boss presets.
- Charge count equals PoB's calculated max for that loadout, never more.
- An ailment with a 99% calculated chance stays **off**; with 100% it's on.
- Every non-default option has an evidence record, and each source exists in that stage's loadout.
- Unallocating or unequipping the source turns the option off after regeneration.
