---
name: build-validation
description: Checklist and headless procedure for checking that a generated build is valid at every stage. Use before declaring any solver change done, in PR review, and by the build-validator agent.
---

# Build validation

Run headless through `HeadlessWrapper`. For each build in the **reference matrix** (every class × ascendancy ×
2 representative skills listed in `spec/Wizard/matrix.lua`) and every stage, check the following.

## Hard constraints (any failure means FAIL)
- [ ] Endgame stages (`resCapRequired`): elemental resistances ≥ cap after the stage's penalty and bonuses (read from PoB output
      with the stage config applied). Campaign stages: no FAIL, but Notes must warn when under the cap (user decision, #10).
- [ ] Attribute requirements met for every equipped item and gem.
- [ ] Spirit reservation ≤ available spirit.
- [ ] Skill gem level usable at the stage's level (PoB skill data `levelRequirement`). Support tiers ≤ the stage's highest tier
      (`Stages.supportTiers` by area level, user-sourced on #10). Support count ≤ `supportSockets`.
- [ ] Main/temp skill is usable with the equipped weapon.
- [ ] Tree: stage n ⊆ stage n+1 except flagged refunds; every stage's tree ⊆ endgame target tree + flagged leveling nodes.
- [ ] Every utility skill has a recorded PoB gain; none present without one. No movement skill unless the policy issue is decided.
- [ ] No unique or league-specific mod suggested without proven availability in the chosen league.
- [ ] **Trade rule:** every item's level requirement (from PoB) ≤ the stage's `charLevel`; no prices shown anywhere.
- [ ] Every generated item parses fully. Mod tiers are legal for item level, with no duplicate mod groups and no prefix/suffix overflow.
- [ ] Passive points = budget. Tree connected. Superset rule within `maxRespecPoints`.
- [ ] Life/ES ≥ the stage's `defenceFloor` **if the user has set one**; if nil, report `WARN floor not set` (never invent one).
- [ ] **Config (all options, not just charges):** every option that differs from PoB's default has an evidence record whose sources are **present in that stage's
      loadout** (allocated tree/ascendancy node, socketed gem, equipped item or jewel, or the stage preset). Charges need a
      generator, not just max-charge nodes. Charge count = PoB's calculated max, never more. On-kill sources give 0 on boss presets.
      Ailments/conditions are on only if guaranteed (100%). Removing a source turns its option off on regeneration.
- [ ] Loadout links resolve: selecting each loadout activates the matching tree, skill, item and config sets.

## Soft checks (warn)
- DPS increases stage over stage (except across a temp→main swap). Flag any drop over 15%.
- EHP increases stage over stage.
- Chaos res meets the endgame soft target.
- No stage spends more than 25% of points on pure travel nodes.

## Determinism and performance
- Generating twice gives byte-identical build XML.
- Full generation under the time budget (see brief) on the CI machine, scaled.

## Golden builds
`spec/Wizard/golden/*.xml` are approved outputs. A diff is not automatically a failure, but it must be reviewed and
re-approved (`busted --tags=golden-update`). After a patch refresh, expect diffs and review them by hand.

## Report format
```
[FAIL] Witch/Infernalist/Firestorm stage "03 Act 3": cold res 61% < 75% (penalty -10)
[WARN] Ranger/Deadeye/Lightning Arrow stage "06 Early maps": DPS -22% vs previous
Summary: 46 builds × 8 stages, 2 FAIL, 5 WARN
```
