---
name: poe2-mechanics
description: The Path of Exile 2 game rules the Build Wizard encodes, such as skill/support gems, spirit, weapons, resistances and penalties, defences and damage scaling. Use before encoding any game rule, and treat every number as patch-sensitive data that must be checked.
---

# PoE2 mechanics for the wizard

**Rule zero:** anything with a number in it goes in `src/Data/Wizard/*.lua` with `patch` and `source`
fields, never in Lua logic. If PoB's own data or calcs already model it, read it from PoB instead. When unsure,
ask the `poe2-mechanics-expert` agent and check against poe2wiki.net and the current patch notes.

## Skills and gems
- Skill gems come from **uncut skill gems**. Their tier sets the gem level and gates which skills you can cut.
  Many skills are only available from a certain gem tier, which is why the main skill can unlock "late".
- Support gems slot into a skill's support sockets. Support socket count grows with gem level and items
  (check PoB data for current rules). Supports have tags that must match the skill.
- Most skills **require a weapon type** (bow, crossbow, quarterstaff, mace, spear, wand/staff for many spells, etc.).
  The weapon requirement is the main constraint when choosing temp skills and weapons.
- Each gem has an attribute requirement colour (Str/Dex/Int). Plan attributes per stage.

## Spirit
- Persistent buffs, auras, minion reservations and meta gems reserve **Spirit**. Spirit comes from quest
  rewards, certain bases (sceptres, some body armours/amulets), and nodes.
- The wizard must keep total reservation within spirit at every stage. Read reservation values from PoB gem data.

## Resistances (the most important rule for us)
- Elemental resistances cap at 75% by default. Max res can be raised by specific mods and nodes.
- The campaign and endgame apply **cumulative elemental resistance penalties** at thresholds. These grew to about
  -60% by endgame in recent patches, and higher map tiers have added further penalties. **Chaos res is not penalised.**
- Campaign bonuses grant permanent resistance. Model them as stage-dependent bonuses.
- Required uncapped res per element at stage *s* = `cap - penalty(s) - bonuses(s) - tree(s) - other`,
  and gear must cover the rest. Keep these numbers in `src/Data/Wizard/Stages.lua`, never in code.
- Chaos res: aim for a **soft target** by endgame (data-driven, e.g. 0%+), not a hard constraint early.

## Defences
- Life, Energy Shield, Armour, Evasion, block, deflection-style mechanics (check current patch). Base type
  determines the defence (Str = Armour, Dex = Evasion, Int = ES, and hybrids).
- The defence style follows the class and ascendancy unless the user overrides it. Choose armour bases accordingly.
- For EHP use PoB's own outputs (e.g. total EHP / max hit taken), not our own formulas.

## Damage scaling
Derive the **scaling profile** for the main skill from its tags and from PoB's modifier sources:
- Damage type (physical, fire, cold, lightning, chaos) and form (attack/spell, projectile, area, melee, minion, DoT).
- **Attacks** scale mostly with **weapon local stats** (flat damage, % physical, attack speed, crit) and
  generic "increased damage" and "more" multipliers from supports.
- **Spells** scale with spell level (+levels on gear), spell damage, cast speed and crit on wands, staves and focuses.
- **Minions** scale with minion levels, minion damage, and spirit for more minions.
- **DoT/ailments**: magnitude, duration, the relevant damage type and the ailment chance.
The profile is a weighted stat list. Gear, jewel and tree solvers all read it. Compute weights by
**perturbation**: add a small amount of each candidate stat via PoB and measure the DPS change. Don't hand-tune.

## Config conditions
Charges, ailments on the enemy and player conditions are **never** assumed. See `config-planning` for the rules and evidence records.

## Weapons
For attack skills the weapon is the single biggest damage source. For each stage pick a base available at
that item level with the best implicit for the profile, and target local damage mods. Spell builds want
+skill levels and spell damage on the weapon/focus. Never let the wizard put a weapon type in the plan
that the main or temp skill can't use.
