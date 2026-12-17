# Core file touches

Every change to a file outside `src/Classes/BuildWizardTab.lua`, `src/Modules/Wizard/`, `src/Data/Wizard/`
and `spec/Wizard/` is logged here so upstream rebases stay painless.
Every touch in `Build.lua` carries the comment `Build Wizard (docs/CORE_TOUCHES.md)`, so `grep "CORE_TOUCHES" src` finds them all.

| File | Change | Why | Upstreamable? |
|---|---|---|---|
| `src/Modules/Build.lua` (after `self.savers = {...}`) | Construct `BuildWizardTab` inside `pcall`; register it as saver `BuildWizard` | Tab must exist and persist its inputs; a wizard error must never stop a build from opening | Maybe, as a plugin hook |
| `src/Modules/Build.lua` (sidebar buttons, after `modeCompare`) | `modeWizard` button, shown only if the tab was constructed | Way into the tab | Maybe |
| `src/Modules/Build.lua` (`OnFrame` tab draw chain) | `elseif self.viewMode == "WIZARD" and self.buildWizardTab` branch | Draw the tab | Maybe |
| `src/Modules/Build.lua` (`self.unsaved = ...`) | Also true when `buildWizardTab.modFlag` | Changing wizard inputs marks the build unsaved, like other tabs | Maybe |
| `update_manifest.py` | New `--source-repo OWNER/NAME` option (default: upstream, so output is unchanged without it) | A fork's manifest must point the updater at the fork's raw URLs (distribution option A, #7) | Yes |
