#!/usr/bin/env bash
# Publishes the current commit as the update channel that installed Build Wizard copies read from: branch wizard-release on
# your fork, whose manifest.xml points at the fork's raw GitHub URLs (PoB's updater downloads whatever the manifest lists).
# Same idea as upstream's beta branch (.github/workflows/beta.yml). Called by scripts/release.sh; can be run alone.
# Usage (from repo root, on branch build-wizard, after a release commit is pushed):
#   bash scripts/publish-update-channel.sh [--dry-run]
set -euo pipefail
DRY=0; [ "${1:-}" = "--dry-run" ] && DRY=1
CHANNEL="wizard-release"   # fixed once users install: installed copies remember it (docs/WIZARD_DISTRIBUTION.md)
fail() { echo "UPDATE CHANNEL STOPPED: $*"; exit 1; }

REPO="$(git remote get-url origin | sed -E 's#(git@github.com:|https://github.com/)##; s#\.git$##')"
case "$REPO" in PathOfBuildingCommunity/*) fail "origin is upstream, not your fork";; esac
[ "$(git branch --show-current)" = "build-wizard" ] || fail "switch to build-wizard first"
[ -z "$(git status --porcelain)" ] || fail "uncommitted changes - commit or stash them"
VERSION="$(sed -nE 's/.*version = "([0-9]+\.[0-9]+\.[0-9]+)".*/\1/p' src/Modules/Wizard/Version.lua)"
[ -n "$VERSION" ] || fail "couldn't read the wizard version"
PY="$(command -v python3 || true)"; "$PY" -c "" >/dev/null 2>&1 || PY="$(command -v python || true)"
[ -n "$PY" ] || fail "Python 3.10+ is needed (update_manifest.py)"

WT="$(mktemp -d)"; trap 'git worktree remove --force "$WT" >/dev/null 2>&1 || true' EXIT
git worktree add -q --detach "$WT" HEAD
(
  cd "$WT"
  "$PY" update_manifest.py --quiet --in-place --set-version "$VERSION" --source-repo "$REPO"
  git checkout -q -B "$CHANNEL"
  git add manifest.xml
  git -c user.name="Build Wizard release" -c user.email="noreply@users.noreply.github.com" commit -q -m "Update channel: Build Wizard v$VERSION"
  echo "Manifest for v$VERSION: $(grep -c '<File ' manifest.xml) files, source https://raw.githubusercontent.com/$REPO/{branch}/"
  if [ $DRY -eq 1 ]; then echo "[dry-run] would force-push $CHANNEL to $REPO"; exit 0; fi
  git push -q --force origin "$CHANNEL"
  echo "Published $CHANNEL (v$VERSION) -> https://github.com/$REPO/tree/$CHANNEL"
)
