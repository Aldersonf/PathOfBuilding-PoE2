# How Build Wizard reaches players (decision on #7: option A)

Players install a full copy of Path of Building built from this fork. That copy updates itself with PoB's own updater
(`src/UpdateCheck.lua`), which downloads whatever its `manifest.xml` lists from the manifest's `<Source>` URLs.

- **Update channel:** branch `wizard-release` on the fork. `scripts/release.sh` calls `scripts/publish-update-channel.sh`,
  which regenerates `manifest.xml` with `update_manifest.py --source-repo <fork>` (file hashes plus fork URLs) and
  force-pushes it there. Same idea as upstream's `beta` branch (`.github/workflows/beta.yml`).
- **The branch name is fixed.** An installed copy's local manifest records `branch="wizard-release"` and the updater keeps it
  (`UpdateCheck.lua`, the `Version` element it rewrites), so renaming it strands every installed copy.
- **A source checkout never updates:** its manifest has no branch or platform, so PoB switches on dev mode (`Launch.lua`).
- **Upstream installs lose the wizard on their next update:** the updater deletes files that are not in its manifest. Players
  must install the fork's copy, not copy the files into upstream's.
- The fork must stay public (the updater uses `raw.githubusercontent.com`).

## Not done yet
- **The install zip** (first install): the manifest in it needs `<Version number=... branch="wizard-release" platform="win32" />`,
  and the files laid out as PoB's installer does (runtime files at the root, `src/` contents beside them).
- **Product name, licence line for the wizard's own files, and a distinct "unofficial fork" label** (`docs/LICENSE_REVIEW.md`).
