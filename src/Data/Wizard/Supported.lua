-- Class/ascendancy + main-skill pairs the generator supports so far. Every other class, ascendancy and skill is still
-- listed in the wizard, labelled "coming soon". Phase 2 widens this to all classes and skills.
-- Names must match PoB's tree and gem data exactly (checked by spec/Wizard/wizard_tab_spec.lua).
return {
	patch = "0.5.x",
	pairs = {
		-- source: user decision on issue #8 (2026-12-10): Spark is Tier 1 in PoB's gem data, so no temporary skill is needed
		{ class = "Sorceress", ascendancy = "Stormweaver", skill = "Spark" },
	},
}
