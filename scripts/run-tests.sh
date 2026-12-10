#!/usr/bin/env bash
# Single entry point for tests, used locally, by release.sh and by CI.
# Phase 0 must make this match PoB's own CI setup (see .github/workflows in upstream) so it runs identically everywhere.
set -euo pipefail
command -v busted >/dev/null || { echo "busted not installed - see Phase 0 setup"; exit 2; }
busted "$@"
