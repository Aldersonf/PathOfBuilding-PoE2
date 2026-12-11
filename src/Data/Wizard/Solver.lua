-- Build Wizard solver settings. Design choices, not game facts: each says why. Tuned in Phase 3 (tree) and Phase 4 (gear).
return {
	patch = "0.5.x",
	-- design choice (#10, crude Phase 1 solver): damage and defence count equally, each relative to the stage's starting value,
	-- so neither dominates (passive-pathing skill: "normalise against the stage baseline")
	score = { damage = 1, defence = 1 },
	-- design choice (#10, after comparing with three endgame Spark builds): greedy choices get stuck on whichever defence
	-- they start with (with little energy shield, every energy shield node looks weak). So the endgame is solved once per
	-- style, each scoring defence by its own stat, and the whole build PoB scores best (by effective health) is kept.
	defenceStyles = {
		{ name = "life", defence = "ehp" },
		{ name = "energy shield", defence = "energyShield" },
	},
	-- design choice (leveling-plan skill, "Temp skill selection"): a temp skill must share the main skill's weapon type
	-- (hard rule), then is ranked by shared damage types (tree and gear carry over), then shared delivery, then PoB's DPS.
	-- Names are PoB SkillType keys (Data/Global.lua).
	tempSkill = {
		damageTypes = { "Physical", "Fire", "Cold", "Lightning", "Chaos" },
		deliveryTypes = { "Attack", "Spell", "Projectile", "Area", "Melee", "Minion" },
	},
	tree = {
		-- design choice: nodes further than this many points from the tree are not considered in one step (keeps generation fast)
		maxPathLength = 6,
	},
	gear = {
		-- design choice: generated items assume the lowest roll of each mod, so the build is never overstated (CLAUDE.md rule 7)
		affixRoll = 0,
		-- source: user decision on #10 (2026-12-11): normal bases only for now. Bases with these PoB base tags are skipped:
		-- runeforged (league-mechanic Verisium bases), demigods and not_for_sale (special and event bases)
		excludedBaseTags = { "runeforged", "demigods", "not_for_sale" },
		-- design choice (#10): a weapon base is worth what it can roll (e.g. "+levels to spells"), so weapon bases are compared
		-- with their best affix; other bases are compared bare, with affixes only breaking ties (keeps generation fast)
		lookaheadSlots = { ["Weapon 1"] = true, ["Weapon 2"] = true },
		-- the slots the slice fills; flasks and charms stay empty until PoB can model their uptime from the build (config-planning)
		slots = { "Weapon 1", "Weapon 2", "Helmet", "Body Armour", "Gloves", "Boots", "Amulet", "Ring 1", "Ring 2", "Belt" },
	},
}
