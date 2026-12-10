#!/usr/bin/env bash
# Sets up GitHub tracking for the Build Wizard on YOUR fork: issues enabled, labels,
# one milestone per phase, starter issues per phase, and a pinned "Project log" issue.
# Safe to re-run: it skips anything that already exists.
# Run from inside your PathOfBuilding-PoE2 clone:  bash scripts/github-tracking-setup.sh
set -euo pipefail

ORIGIN_URL="$(git remote get-url origin)"
REPO="$(echo "$ORIGIN_URL" | sed -E 's#(git@github.com:|https://github.com/)##; s#\.git$##')"
case "$REPO" in PathOfBuildingCommunity/*) echo "origin points at upstream, not your fork. Aborting."; exit 1;; esac
echo "Setting up tracking on $REPO"

# Forks have issues switched off by default.
gh repo edit "$REPO" --enable-issues >/dev/null

label() { gh label create "$1" --repo "$REPO" --color "$2" --description "$3" 2>/dev/null || true; }
label "wizard"            "5319e7" "Build Wizard work"
label "type:feature"      "1d76db" "New capability"
label "type:bug"          "d73a4a" "Something generated wrongly or broke"
label "type:data"         "fbca04" "Patch-sensitive game data (Stages.lua etc.)"
label "needs-player"      "e99695" "Needs a PoE2 player's judgement - over to you"
label "blocked"           "b60205" "Can't proceed until something else is resolved"
label "claude-in-progress" "0e8a16" "Claude is currently working on this"
label "project-log"       "c5def5" "Session-by-session record"
label "upstream-break"    "b60205" "Upstream PoB change broke the wizard"

existing_ms="$(gh api "repos/$REPO/milestones?state=all&per_page=100" --jq '.[].title')"
milestone() { grep -qxF "$1" <<<"$existing_ms" || gh api "repos/$REPO/milestones" -f title="$1" -f description="$2" >/dev/null; }

existing_issues="$(gh issue list --repo "$REPO" --state all --limit 500 --json title --jq '.[].title')"
issue() { # title milestone labels body
  grep -qxF "$1" <<<"$existing_issues" && return 0
  if [ -n "$2" ]; then gh issue create --repo "$REPO" --title "$1" --milestone "$2" --label "$3" --body "$4" >/dev/null
  else gh issue create --repo "$REPO" --title "$1" --label "$3" --body "$4" >/dev/null; fi
  echo "  + $1"
}

M0="Phase 0 - Spike";        milestone "$M0" "Prove loadouts can be created and reloaded headless"
M1="Phase 1 - Vertical slice"; milestone "$M1" "One class + one skill, Act 1 + Endgame, complete and validator-clean"
M2="Phase 2 - Gems + temp skill"; milestone "$M2" "Every stage has a valid skill set"
M3="Phase 3 - Tree pathing"; milestone "$M3" "Sensible trees with continuity"
M4="Phase 4 - Gear + resistances"; milestone "$M4" "Realistic items, weapon progression, res capped every stage"
M5="Phase 5 - Jewels";       milestone "$M5" "Jewels only where they add value"
M6="Phase 6 - Notes + polish"; milestone "$M6" "Plain-English guide, health card, UX sign-off"
M7="Phase 7 - Patch pipeline"; milestone "$M7" "Data refresh with no Lua changes"

F="wizard,type:feature"; D="wizard,type:data"
echo "Creating issues..."
issue "P0: Find how Build.lua links tree/skill/item/config sets into a loadout" "$M0" "$F" "Document the real mechanism in .claude/skills/pob2-codebase. Acceptance: skill updated with file paths + function names."
issue "P0: Find the calc-override API for what-if scoring" "$M0" "$F" "How TreeTab power report / ItemsTab compare evaluate changes without mutating the build. Record in pob2-codebase."
issue "P0: Headless spike spec - 2 loadouts, save, reload" "$M0" "$F" "spec/Wizard/spike_spec.lua per project-roadmap Phase 0. Acceptance: spec green; user confirms loadouts switch in PoB."
issue "P0: PoBAdapter + self-test + contract and boundary specs" "$M0" "$F" "upstream-compatibility skill rules 1-3. Only the adapter touches PoB internals."
issue "P0: run-tests.sh matching PoB CI + enable upstream-watch workflow" "$M0" "$F" "Match PoB's own CI tool versions in scripts/run-tests.sh and .github/workflows/upstream-watch.yml. User enables Actions on the fork; workflow runs green once."
issue "Backlog: self-found (SSF) mode" "" "wizard" "v1 is trade-only. Later: drop-based gear limits per act, no uniques unless farmable. Not before v1.0."
issue "Distribution: investigate PoB updater and decide release channel" "" "wizard,needs-player" "See upstream-compatibility skill. Licence check DONE: see docs/LICENSE_REVIEW.md (MIT - modified fork may be redistributed if LICENSE.md is kept; never modify base64.lua; call it unofficial). Remaining: confirm the Wizard code licence (MIT recommended), then choose: contribute upstream / own release channel / personal use. Must be decided before sharing with anyone."
issue "P1: Choose the slice class + skill" "$M1" "wizard,needs-player" "Pick ONE class/ascendancy and ONE main skill for the vertical slice. Claude can suggest a PoB-well-supported option; you decide."
issue "P1: Wizard tab - pickers (all skills, labelled), league, Generate, persistence" "$M1" "$F" "All skills listed with weapon + unlock labels; non-slice skills show 'coming soon'. Log Build.lua touch in CORE_TOUCHES.md."
issue "P1: Crude endgame solve for the slice (tree, supports, gear + res, config)" "$M1" "$F" "Endgame first. Res must be capped. Config evidence-based."
issue "P1: Act 1 stage as subset of endgame tree (+ temp skill if needed)" "$M1" "$F" "Plan backwards, build forwards."
issue "P1: Player check - is the slice a real build?" "$M1" "wizard,needs-player" "Open in PoB; confirm it is a real (rough) build."
issue "Decide defence floors (life/ES per stage) and hardcore floors" "$M2" "wizard,needs-player,type:data" "Stages.lua defenceFloor/hardcoreFloors are nil on purpose (no invented numbers). Claude proposes values with reasoning; you decide."
issue "Decide utility-skill policy (movement skill, boss-skill min gain)" "$M2" "wizard,needs-player" "Curses/buffs/auras are included only on measured PoB gain. Decide: include a movement skill? Minimum gain for a separate boss skill?"
issue "P2: Ascendancy 'pick for me' by endgame comparison" "$M2" "$F" "Generate endgame per ascendancy, pick highest PoB score, show comparison."
issue "P2: Skill list sorted by PoB-scored fit with ascendancy" "$M2" "$F" "No class filtering; all skills visible."
issue "P2: Utility skills by measured gain + spirit" "$M2" "$F" "leveling-plan skill. Record gain per utility skill."
issue "P2: Fill and source Stages.lua for current patch" "$M2" "$D" "Every row needs patch + source. Verify with poe2-mechanics-expert."
issue "P2: Scaling profile by perturbation" "$M2" "$F" "Stat weights from PoB output, no hand tuning."
issue "P2: Temp-skill picker" "$M2" "$F" "Same weapon type mandatory; see leveling-plan skill."
issue "P2: Supports + spirit budget per stage" "$M2" "$F" "Within maxGemTier / supportSlots / spirit."
issue "P2: Config planner - evidence-based Configuration tab" "$M2" "$F" "config-planning skill. Only 100%-present sources; no probability thresholds. Evidence records, stage presets, re-score loop. Acceptance: config_spec green; validator config checks pass."
issue "P2: Config source scanner - prove sources from tree, ascendancy, gems, items" "$M2" "$F" "Find how PoB records each modifier's source; map relevant config options to providing modifiers in the current stage loadout. Acceptance: config_spec cases for tree-node and item generators pass."
issue "P2: Review temp-skill picks for 6 class/skill combos" "$M2" "wizard,needs-player" "Claude posts the picks as a comment; user says which look wrong and why."
issue "P3: Endgame-first backwards tree pather" "$M3" "$F" "passive-pathing skill. Target tree first; earlier stages are subsets; flagged leveling nodes."
issue "P3: Weapon set passive points - confirm PoB representation + policy" "$M3" "$F" "Record in pob2-codebase; never assume in-game allocation."
issue "P3: Respec notes (refund count; gold only if sourced)" "$M3" "$F" ""
issue "P3: Beam look-ahead + caching + time budget" "$M3" "$F" "Deterministic; under time budget."
issue "P3: Player review of 3 generated trees" "$M3" "wizard,needs-player" "List 'no one would path that' choices; each becomes a test or weight change."
issue "P4: Weapon selection + progression" "$M4" "$F" "gear-generation skill."
issue "P4: League availability for uniques and league-specific mods" "$M4" "$F" "Suggest only if PoB data proves availability in the chosen league; otherwise rare fallback."
issue "P4: Realistic rare generator (tiers, affix limits, mod groups)" "$M4" "$F" "Every item parses; legal tiers for ilvl."
issue "P4: Resistance solver" "$M4" "$F" "Zero res failures across the reference matrix."
issue "P4: Attribute solver + trade shopping list data" "$M4" "$F" "Trade rule: level requirement <= stage charLevel. Stat wording usable in trade filters. Rare fallback for every unique. No prices."
issue "P4: Config planner - gear-provided sources" "$M4" "$F" "Charge generators, ailment chance on items, flasks/charms picked up by the config planner with evidence."
issue "P4: Player review - do items look findable?" "$M4" "wizard,needs-player" ""
issue "P5: Jewel socket valuation + jewel generator" "$M5" "$F" "jewel-planning skill; gear<->jewel second pass."
issue "P6: Explain.lua - stage checklist + shopping list in Notes" "$M6" "$F" ""
issue "P6: Health card, progress bar, cancel, unsupported-skill messages" "$M6" "$F" ""
issue "P6: New-player Act 1 test" "$M6" "wizard,needs-player" "Someone new follows Notes for Act 1 unaided."
issue "P7: Reference-integrity spec + golden builds" "$M7" "$F" ""
issue "P7: WIZARD_CHANGELOG + patch-refresh dry run" "$M7" "$D" ""

LOG_TITLE="Project log (Claude session records)"
if ! grep -qxF "$LOG_TITLE" <<<"$existing_issues"; then
  gh issue create --repo "$REPO" --title "$LOG_TITLE" --label "wizard,project-log" --body \
"Every Claude session ends with a comment here: what was done, what's next, open questions. Start every session by reading the latest comment. Do not close." >/dev/null
  num="$(gh issue list --repo "$REPO" --label project-log --json number --jq '.[0].number')"
  gh issue pin "$num" --repo "$REPO" >/dev/null 2>&1 || true
  echo "  + $LOG_TITLE (#$num, pinned)"
fi
echo "GitHub tracking ready: https://github.com/$REPO/issues"
