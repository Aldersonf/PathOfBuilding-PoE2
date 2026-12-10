---
name: project-roadmap
description: Runs the PoB2 Build Wizard project end to end, covering Git setup, the phase-by-phase plan, prompts, agents, done criteria, checkpoints and progress tracking. Use at the start of every session, or when the user says "next phase", "where are we", "carry on", or asks to set up the project.
---

# PoB2 Build Wizard: project roadmap

This skill is the project's driver. **Every session starts here.**

## Where the record lives
- **GitHub Issues on the user's fork is the source of truth.** One milestone per phase, one issue per task, and a pinned
  **"Project log (Claude session records)"** issue with one comment per session.
- `docs/PROGRESS.md` is a short offline summary, kept in sync at the end of each session.
- Always pass `--repo <owner>/PathOfBuilding-PoE2` (the fork, from `git remote get-url origin`) to `gh`. **Never create
  issues or PRs on PathOfBuildingCommunity.** In a fork, `gh pr create` defaults to upstream, so always set `--repo` and `--base build-wizard`.

## Start of every session
1. Read the latest comment on the project log: `gh issue view <log#> --repo $REPO --comments` (find it with `gh issue list --repo $REPO --label project-log`).
2. **Check for `upstream-break` issues first** (`gh issue list --repo $REPO --label upstream-break --state open`). If any are open, fix those
   before phase work (see `upstream-compatibility`). Also merge any green "Sync with upstream PoB" PR after a quick check.
3. List open work for the current phase: `gh issue list --repo $REPO --milestone "<Phase N - ...>" --state open`.
   Also check `--label needs-player` for answers the user has left, and `--label type:bug`.
4. Run `git status` and `git branch --show-current`. If there are uncommitted changes, ask before committing or discarding.
5. Tell the user in two lines: where we are, and which issue(s) this session tackles.
6. Pick one issue. Add the `claude-in-progress` label. Check out the phase branch (create it from `build-wizard` if it doesn't exist).

## During the session
- Reference the issue in every commit: `phase-2: temp skill picker scoring (#14)`.
- Anything needing a player's judgement becomes a `needs-player` issue (or a comment on the existing one) with a specific question. Don't guess.
- Validator failures that won't be fixed this session become `type:bug` issues with the exact FAIL line.
- New ideas outside the phase go in issues with no milestone. Don't do them now.
- Decisions go in a comment on the relevant issue, as "Decision: … because …".

## End of every session
1. Run the tests (`busted`). Don't merge red tests into `build-wizard`.
2. Commit and push the phase branch.
3. Comment on each touched issue: what changed, what's left. Remove `claude-in-progress`. Close the issue only if its acceptance criteria are met **and** need no player check.
4. Post the session record on the project log:
   ```
   ## Session YYYY-MM-DD
   Phase: N - name · Branch: phase-N-...
   Done: #12 closed, #14 progress (scoring works, tie-break pending)
   Tests: 41 pass / 0 fail · Validator: 0 FAIL, 3 WARN
   Next: finish #14, then #15
   Needs you: #16 - check temp-skill picks (comment there)
   Try in PoB: open Wizard tab → Witch/Firestorm → Generate → check loadout 02
   ```
5. Update `docs/PROGRESS.md` to match.
6. When every issue in the milestone is closed and the user has confirmed in PoB, open a PR **into the fork's** `build-wizard`:
   `gh pr create --repo $REPO --base build-wizard --head <phase-branch> --title "Phase N: ..." --body "Closes #.., #.."`, then merge it.
7. **Release the milestone** with the `release-management` skill: dry run → show the user → run `scripts/release.sh minor --milestone "<Phase N - ...>"`.
   This tags the version, publishes a GitHub Release, closes the milestone and logs it. A phase isn't `done` until it's released.

## Project setup (once)
If the repo isn't set up yet (no `upstream` remote, or the kit files are missing), walk the user through
`setup.sh` (Mac/Linux) or `setup.ps1` (Windows) from the kit. It needs Git and the GitHub CLI (`gh`), logged in with `gh auth login`.
The script forks PathOfBuildingCommunity/PathOfBuilding-PoE2, clones it, adds `upstream`, creates the `build-wizard` branch,
copies the kit in, commits and pushes, then runs `scripts/github-tracking-setup.sh` (labels, milestones, starter issues, pinned project log). If tracking wasn't set up, run that script. It's safe to re-run. Afterwards: install LuaJIT + busted for tests (match `.github/workflows`).

## Keeping up with upstream PoB2 (monthly, or after a PoB release)
```
git checkout build-wizard
git fetch upstream
git rebase upstream/dev        # conflicts should only touch files listed in docs/CORE_TOUCHES.md
busted
git push --force-with-lease
```
After a **game patch**, run the `patch-refresh` skill with the `data-curator` agent.

---

## The phases

Each phase lists: goal · agents · steps · done when · user checkpoint.
Never start a phase until the previous one is `done` **and** the user has confirmed it in PoB.

### Phase 0: Spike (branch `phase-0-spike`)
- **Goal:** prove we can create and reload loadouts headless. Everything depends on this.
- **Agents:** `pob-lua-engineer`, then `build-validator`.
- **Steps:** find how `Build.lua` links a loadout's tree, skill, item and config sets. Create `PoBAdapter.lua` with `SelfTest()`, `scripts/run-tests.sh` matching PoB's CI, and `adapter_contract_spec.lua` + `boundary_spec.lua`. Write `spec/Wizard/spike_spec.lua` **through the adapter**: new build → set class → allocate a few nodes → add one skill gem → equip one item → create a 2nd loadout with different values → save XML → reload → assert both loadouts are intact. Write findings into `skills/pob2-codebase` (replace "confirm" notes with facts).
- **Done when:** the spike, contract and boundary specs pass, the upstream-watch workflow runs green once (user enables Actions on the fork), and `pob2-codebase` documents the real loadout mechanism and calc-override function names.
- **Checkpoint:** the user imports the saved test build into PoB and switches between the two loadouts.

### Phase 1: Vertical slice (`phase-1-slice`): one class, one skill, end to end
- **Goal:** the earliest possible real result. Press Generate and get a complete build for **one class and one skill** (the user
  picks the pair at the start of the phase), with two loadouts: **Act 1** and **Endgame**. Crude is fine; complete is the point.
- **Agents:** `pob-lua-engineer` (tab, adapter), `build-optimizer` (crude solvers), `build-validator`, `new-player-ux-reviewer`.
- **Steps:**
  1. `BuildWizardTab.lua`: Class → Ascendancy → Skill (all skills listed with weapon and unlock labels; skills outside the slice show
     "coming soon") → League → Generate. Persist inputs. Log core touches.
  2. Crude solvers through the adapter, in this order: endgame first (greedy tree, supports by perturbation, a basic gear set with the
     **res solver** so res is capped, evidence-based config), then the Act 1 stage as a subset of the endgame tree (plus a temp skill if needed).
  3. Write both loadouts and a minimal Notes page.
- **Done when:** for the chosen pair, Generate produces both loadouts with zero validator FAILs (res capped, items legal, config evidenced),
  saves and reloads, and deterministic output.
- **Checkpoint:** the user opens it in PoB and confirms that it's a real, if rough, build. **This is the motivation milestone.**
  Every phase after this widens (more classes, skills, stages) or deepens (better choices) something that already works.

### Phase 2: Gems + temp skill, widened (`phase-2-gems`)
- **Goal:** all classes, all skills, all stages have a valid skill set (widening the slice).
- **Agents:** `leveling-designer` (fill and verify `Stages.lua` with real numbers), `poe2-mechanics-expert` (verify), `build-optimizer` (support scoring), `build-validator`.
- **Steps:** finish `Stages.lua` with sourced values (defence floors only if the user has decided them). Utility skills per `leveling-plan`. Ascendancy "pick for me" by endgame comparison. Build the scaling profile by perturbation. Temp-skill picker per `leveling-plan`. Supports per stage within tier and slot limits. Spirit budget. Swap-stage note.
  **Config planner** per `config-planning`: relevant options from PoB, sources proven from the stage's tree/ascendancy/gems/items, evidence records, stage presets, "What these numbers assume" data. No probability thresholds.
- **Done when:** the validator shows zero gem/spirit/weapon/config failures across the reference matrix.
- **Checkpoint:** the user reviews temp-skill picks for 5–6 class/skill combos. Do they match what a real player would use?

### Phase 3: Tree pathing, deepened (`phase-3-tree`), the hardest phase
- **Goal:** endgame-first backwards pathing for every stage, weapon-set policy, refund and gold notes.
- **Agents:** `build-optimizer` (lead), `poe2-mechanics-expert`, `build-validator`.
- **Steps:** follow `passive-pathing`. Start with greedy only, get it correct, then add the beam look-ahead. Cache base outputs. Measure solve time.
- **Done when:** point counts are right, trees are connected, the superset rule holds, output is deterministic, and the time budget is met.
- **Checkpoint:** the user opens 3 builds in the Tree tab and lists any "no one would path that" choices. Feed each back as a test or weight change, never as a special case.

### Phase 4: Gear + resistances, deepened (`phase-4-gear`)
- **Goal:** trade-rule items, league availability, weapon progression, all slots, res capped every stage.
- **Agents:** `build-optimizer` (lead), `poe2-mechanics-expert`, `build-validator`.
- **Steps:** follow `gear-generation`: weapon → armour → jewellery → res solver → attributes → fill. Budget tiers. Shopping list data.
  Extend the config planner to gear-provided sources (charge generators, ailment chance on items, flasks/charms).
- **Done when:** **zero** res failures in the full matrix, every item parses, and mod tiers are legal for item level.
- **Checkpoint:** the user checks whether the items look findable for that act, or are fantasy gear.

### Phase 5: Jewels (`phase-5-jewels`)
- **Agents:** `build-optimizer`, `build-validator`.
- **Steps:** follow `jewel-planning`. Socket value estimate feeds the tree pather. Gear↔jewel second pass.
- **Done when:** jewels are only pathed when they add net value, and validation passes.

### Phase 6: Notes + polish (`phase-6-polish`)
- **Agents:** `pob-lua-engineer`, `new-player-ux-reviewer` (lead), `leveling-designer`.
- **Steps:** `Explain.lua` writes the stage checklist and shopping list into Notes. Health card (green/amber/red) in the tab. Progress bar and cancel. Error messages for unsupported skills.
- **Done when:** the UX reviewer signs off and specs pass.
- **Checkpoint:** if possible, a real new player follows the Notes for Act 1 with no help.

### Phase 7: Patch pipeline (`phase-7-patch`)
- **Agents:** `data-curator`, `build-validator`.
- **Steps:** the reference-integrity spec (every id in Wizard data exists in PoB data). Golden builds in `spec/Wizard/golden/`. `docs/WIZARD_CHANGELOG.md`.
- **Done when:** a simulated data change flows through with no Lua edits, and golden diffs are reviewable.

---

## Rules that apply to every phase
- Small commits. One phase per branch. Never commit directly to `dev` or `main`.
- Never fix a failing build with a special case in Lua. Fix the data, the rule or the weight.
- If a game fact is uncertain, stop and ask `poe2-mechanics-expert`. If it's still unclear, add it to "Open questions for the user" in PROGRESS.md.
- If a phase overruns its estimate in the brief, tell the user and propose cutting scope before carrying on.
