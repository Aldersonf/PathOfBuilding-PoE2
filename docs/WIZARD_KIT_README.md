# PoB2 Build Wizard: Claude project kit

## Quick start (does all the Git setup for you)
1. Install Git (https://git-scm.com) and the GitHub CLI (https://cli.github.com), then run `gh auth login`.
2. Unzip this kit and open a terminal in the unzipped folder.
3. Run the setup script:
   - Windows: `powershell -ExecutionPolicy Bypass -File .\setup.ps1`
   - Mac/Linux: `bash setup.sh`
   It forks PathOfBuilding-PoE2 to your GitHub, clones it to ~/Projects, creates the `build-wizard` branch,
   copies this kit in, commits and pushes. It also sets up GitHub Issues on your fork: a milestone per phase,
   starter issues and a pinned "Project log" issue where Claude records every session.
4. `cd ~/Projects/PathOfBuilding-PoE2` and run `claude`.
5. Type: **Use the project-roadmap skill and start the next phase.** Say the same thing at the start of every session.

## What's inside
- `CLAUDE.md`: the operating brief Claude reads every session
- `docs/PRODUCT_BRIEF.md`: what we're building, roadmap, risks
- `docs/PROGRESS.md`: phase tracker Claude updates every session
- `docs/CORE_TOUCHES.md`: log of edits to upstream PoB files
- `.claude/skills/`: 12 skills (including `upstream-compatibility`: survive PoB/PoE2 updates, `config-planning`: no config assumptions), plus `project-roadmap` (drives the project) and `release-management` (versions and releases)
- `.github/workflows/upstream-watch.yml`: daily check that the latest PoB still works with the wizard (enable Actions on your fork once)
- `scripts/release.sh`: versioned releases when a milestone is hit (tag, changelog, GitHub Release, milestone closed)
- `docs/WIZARD_CHANGELOG.md`, `src/Modules/Wizard/Version.lua`: changelog and current version
- `.claude/agents/`: 7 agents
- `src/Data/Wizard/Stages.lua`: data format example (placeholder values, to be verified in Phase 2)
