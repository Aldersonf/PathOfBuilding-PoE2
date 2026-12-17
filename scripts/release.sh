#!/usr/bin/env bash
# Build Wizard release: version bump, changelog, tag, GitHub Release, milestone close, project-log note.
# Usage (from repo root, on branch build-wizard):
#   bash scripts/release.sh minor --milestone "Phase 0 - Spike"   # phase finished
#   bash scripts/release.sh patch                                 # bug fix / data refresh
#   bash scripts/release.sh major                                 # 1.0.0 - user-approved public release
# Add --dry-run to see what would happen without changing anything.
set -euo pipefail

BUMP="${1:-}"; shift || true
MILESTONE=""; DRY=0; SKIP_TESTS=0
while [ $# -gt 0 ]; do case "$1" in
  --milestone) MILESTONE="$2"; shift 2;;
  --dry-run) DRY=1; shift;;
  --skip-tests) SKIP_TESTS=1; shift;;
  *) echo "Unknown option $1"; exit 1;; esac; done
case "$BUMP" in major|minor|patch) ;; *) echo "First argument must be major, minor or patch"; exit 1;; esac

VERSION_FILE="src/Modules/Wizard/Version.lua"
CHANGELOG="docs/WIZARD_CHANGELOG.md"
BRANCH="build-wizard"
fail() { echo "RELEASE STOPPED: $*"; exit 1; }
run()  { if [ $DRY -eq 1 ]; then echo "[dry-run] $*"; else "$@"; fi; }

# ---- safety checks ----
[ "$(git branch --show-current)" = "$BRANCH" ] || fail "switch to $BRANCH first (merge the phase PR before releasing)"
[ -z "$(git status --porcelain)" ] || fail "uncommitted changes - commit or stash them"
git fetch -q origin
[ "$(git rev-parse HEAD)" = "$(git rev-parse "origin/$BRANCH")" ] || fail "local $BRANCH differs from origin - pull/push first"
REPO="$(git remote get-url origin | sed -E 's#(git@github.com:|https://github.com/)##; s#\.git$##')"
case "$REPO" in PathOfBuildingCommunity/*) fail "origin is upstream, not your fork";; esac
gh auth status >/dev/null 2>&1 || fail "run gh auth login"

if [ $SKIP_TESTS -eq 0 ]; then
  echo "Running tests..."; bash scripts/run-tests.sh >/dev/null || fail "tests are failing (incl. adapter contract)"
fi

if [ -n "$MILESTONE" ]; then
  OPEN="$(gh issue list --repo "$REPO" --milestone "$MILESTONE" --state open --json number --jq 'length')"
  [ "${OPEN:-0}" = "0" ] || fail "milestone '$MILESTONE' still has $OPEN open issue(s)"
fi

# ---- compute version ----
CUR="$(sed -nE 's/.*version = "([0-9]+\.[0-9]+\.[0-9]+)".*/\1/p' "$VERSION_FILE")"
[ -n "$CUR" ] || fail "couldn't read version from $VERSION_FILE"
IFS=. read -r MA MI PA <<<"$CUR"
case "$BUMP" in major) MA=$((MA+1)); MI=0; PA=0;; minor) MI=$((MI+1)); PA=0;; patch) PA=$((PA+1));; esac
NEW="$MA.$MI.$PA"; TAG="wizard-v$NEW"; TODAY="$(date +%Y-%m-%d)"
git rev-parse -q --verify "refs/tags/$TAG" >/dev/null && fail "tag $TAG already exists"
echo "Releasing $CUR -> $NEW ($TAG)"

# ---- release notes from closed issues ----
NOTES="$(mktemp)"
section() { # heading label
  local lines=""
  if [ -n "$MILESTONE" ]; then
    lines="$(gh issue list --repo "$REPO" --milestone "$MILESTONE" --state closed --label "$2" --limit 200 \
             --json number,title --jq '.[] | "- \(.title) (#\(.number))"')"
  fi
  [ -n "$lines" ] && printf '### %s\n%s\n\n' "$1" "$lines" >> "$NOTES"
  return 0
}
[ -n "$MILESTONE" ] && printf 'Milestone: **%s**\n\n' "$MILESTONE" >> "$NOTES"
section "Added" "type:feature"
section "Fixed" "type:bug"
section "Game data" "type:data"
# include hand-written notes under [Unreleased]
awk '/^## \[Unreleased\]/{f=1;next} /^## \[/{f=0} f' "$CHANGELOG" | sed '/^[[:space:]]*$/d' > "$NOTES.unrel" || true
if [ -s "$NOTES.unrel" ]; then printf '### Notes\n' >> "$NOTES"; cat "$NOTES.unrel" >> "$NOTES"; echo >> "$NOTES"; fi
[ -s "$NOTES" ] || echo "- Maintenance release" > "$NOTES"
echo "----- release notes -----"; cat "$NOTES"; echo "-------------------------"

if [ $DRY -eq 1 ]; then echo "[dry-run] would update $VERSION_FILE, $CHANGELOG, tag $TAG, publish GitHub Release, close milestone"; exit 0; fi

# ---- write files ----
sed -i.bak -E "s/version = \"$CUR\"/version = \"$NEW\"/" "$VERSION_FILE" && rm -f "$VERSION_FILE.bak"
awk -v hdr="## [$NEW] - $TODAY" -v notes="$NOTES" '
  /^## \[Unreleased\]/ { print; print ""; print hdr; while ((getline l < notes) > 0) print l; skip=1; next }
  skip && /^## \[/ { skip=0 }
  !skip { print }' "$CHANGELOG" > "$CHANGELOG.tmp" && mv "$CHANGELOG.tmp" "$CHANGELOG"

git add "$VERSION_FILE" "$CHANGELOG"
git commit -qm "release: wizard v$NEW"
git tag -a "$TAG" -m "Build Wizard v$NEW${MILESTONE:+ - $MILESTONE}"
git push -q origin "$BRANCH"
git push -q origin "$TAG"

PRE=""; [ "$MA" = "0" ] && PRE="--prerelease"
gh release create "$TAG" --repo "$REPO" --target "$BRANCH" --title "Build Wizard v$NEW${MILESTONE:+ - $MILESTONE}" --notes-file "$NOTES" $PRE >/dev/null

if [ -n "$MILESTONE" ]; then
  MS_NUM="$(gh api "repos/$REPO/milestones?state=all&per_page=100" --jq ".[] | select(.title==\"$MILESTONE\") | .number")"
  [ -n "$MS_NUM" ] && gh api -X PATCH "repos/$REPO/milestones/$MS_NUM" -f state=closed >/dev/null
fi

LOG="$(gh issue list --repo "$REPO" --label project-log --json number --jq '.[0].number' 2>/dev/null || true)"
[ -n "$LOG" ] && gh issue comment "$LOG" --repo "$REPO" --body "## Release $TAG ($TODAY)
${MILESTONE:+Milestone closed: **$MILESTONE**}
Release: https://github.com/$REPO/releases/tag/$TAG
Roll back to this point any time: \`git checkout $TAG\`" >/dev/null

rm -f "$NOTES" "$NOTES.unrel"
# installed copies update from the wizard-release branch (docs/WIZARD_DISTRIBUTION.md)
bash scripts/publish-update-channel.sh
echo "Released $TAG -> https://github.com/$REPO/releases/tag/$TAG"
