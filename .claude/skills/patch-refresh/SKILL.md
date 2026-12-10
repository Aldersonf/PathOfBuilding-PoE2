---
name: patch-refresh
description: Workflow for updating the wizard after a new PoE2 patch or an upstream PoB2 data update. Covers stage thresholds, penalties, gem tiers, temp-skill overrides, curated uniques and golden builds. Use when a new game version or PoB release lands.
---

# Patch refresh

1. **Rebase** the fork onto upstream `dev`. Resolve conflicts using `docs/CORE_TOUCHES.md` as the list of places that should conflict.
2. **Read the patch notes** (official forum thread plus poe2wiki version page). Extract anything touching: campaign
   structure or acts, resistance penalties or bonuses, spirit sources, gem tiers and unlocks, support socket rules,
   weapon types, jewel types, item level breakpoints, renamed or removed gems and uniques.
3. **Update `src/Data/Wizard/*.lua`.** Bump the `patch` field and put the source URL in the `source` field on every changed row.
4. **Validate references:** a spec asserts that every gem id, base, unique and node referenced in Wizard data exists in
   PoB's current data. Renamed or removed entries fail here first.
5. **Run the full matrix** (`build-validation`). Fix data first. Change solver code only if a mechanic changed.
6. **Review golden diffs** and re-approve.
7. **Changelog:** add a section to `docs/WIZARD_CHANGELOG.md` saying what changed for players.

Never "fix" a failing build by special-casing it in Lua. Find the data or rule that is wrong.
