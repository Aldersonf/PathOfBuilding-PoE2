# Core file touches

Every change to a file outside `src/Classes/BuildWizardTab.lua`, `src/Modules/Wizard/`, `src/Data/Wizard/`
and `spec/Wizard/` is logged here so upstream rebases stay painless.

| File | Change | Why | Upstreamable? |
|---|---|---|---|
| _example_ `src/Modules/Build.lua` | Register Wizard tab + viewMode button | Tab must exist | Maybe, as a plugin hook |
