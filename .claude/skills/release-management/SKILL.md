---
name: release-management
description: Versioning and releases for the Build Wizard, covering semantic versions, changelog, wizard-vX.Y.Z tags, GitHub Releases, milestone closing, hotfixes and rollback. Use when a phase milestone is complete, when shipping a fix or data refresh, or when the user asks about versions, releases or rolling back.
---

# Release management

All releases go through `scripts/release.sh`. **Never tag, bump versions or edit the changelog's released
sections by hand.** The script runs the safety checks.

## Version scheme (SemVer, prefixed tags)
- Tags are `wizard-vX.Y.Z`, so they never clash with PoB's own `vX.Y.Z` tags from upstream.
- The version lives in `src/Modules/Wizard/Version.lua`. Generated builds stamp it into the wizard's XML section
  (`generatorVersion`) and into the Notes footer, so any build can be traced to the wizard that made it.
- `0.x` = pre-release (GitHub marks them as pre-releases). `1.0.0` only when the user says it's ready for other players.

| Event | Bump | Example |
|---|---|---|
| Phase milestone completed + confirmed by user in PoB | minor | Phase 0 → `0.1.0`, Phase 1 → `0.2.0` … Phase 7 → `0.8.0` |
| Bug fix between phases | patch | `0.3.0` → `0.3.1` |
| Data-only refresh after a game patch | patch | `0.8.0` → `0.8.1`; also update `gamePatch` in Version.lua |
| User declares public-ready | major | `1.0.0` |
| Change in the build XML format (old wizard builds no longer regenerate) | major after 1.0, minor before | |

## During work: keep [Unreleased] up to date
When a change matters to players or future sessions, add a one-line bullet under `## [Unreleased]` in
`docs/WIZARD_CHANGELOG.md` in the same commit. The release script moves these notes into the release, together with
the closed issues for the milestone (grouped Added / Fixed / Game data by label).

## Releasing a milestone (the order matters)
1. Every issue in the milestone is closed and the user has confirmed the phase in PoB.
2. The phase PR is merged into `build-wizard` in the fork. Check out `build-wizard` and pull.
3. Dry run first and show the user the notes:
   `bash scripts/release.sh minor --milestone "Phase N - Name" --dry-run`
4. Ask the user to approve, then run it without `--dry-run`. The script:
   checks branch/clean/in sync/tests/no open issues → bumps the version → writes the changelog → commits → annotated tag →
   pushes → GitHub Release (pre-release while 0.x) → closes the milestone → posts on the Project log.
5. Update `docs/PROGRESS.md` (status `done`, version) and commit.

If the script stops, **fix the cause it names. Never bypass it.** `--skip-tests` is only for when busted genuinely can't
run yet (Phase 0 setup), and you must tell the user.

## Hotfix on a released version
Bug found after a release: create an issue labelled `type:bug`, branch `fix/<issue>-slug` from `build-wizard`, fix it, add
a test, PR, merge, then `bash scripts/release.sh patch`.

## Rollback (tell the user this exists; it's their safety net)
- Look at an old version: `git checkout wizard-v0.3.0`, then `git checkout build-wizard` to return.
- Undo a bad merge that's already released: `git revert -m 1 <merge-sha>` on `build-wizard`, then a patch release.
  Never rewrite history on `build-wizard` or delete tags.
- Users of PoB can download the source zip of any release from the GitHub Releases page.

## Upstream sync and versions
Sync PRs come from the daily upstream watch (see `upstream-compatibility`). Before each release, record the PoB version the
contract spec passed against in `testedPoB` (Version.lua) and state it in the release notes as "Compatibility: tested with PoB x.y.z".
Rebasing onto a new PoB2 release doesn't change the wizard version by itself. If the rebase needed code changes to
keep the wizard working, ship them as a patch release with a "Compatibility" note naming the PoB version.
