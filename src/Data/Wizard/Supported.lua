-- Which picks the generator supports. Every class and ascendancy is supported; a main skill is supported when PoB's gem
-- data makes it a damage skill and none of its types is still "coming soon". Names are PoB SkillType keys (Data/Global.lua).
return {
	patch = "0.5.x",
	-- source: user decision on issue #8 (2026-12-10): the Phase 1 slice, still the tab's starting selection
	default = { class = "Sorceress", ascendancy = "Stormweaver", skill = "Spark" },
	-- design choice (user, Phase 2 widening, 2026-12-11): a main skill must deal damage itself; buffs, heralds and
	-- auras can't carry a build
	mainSkillTypes = { "Damage", "Attack", "Minion" },
	-- design choice (same decision): buffs, auras and heralds are utility skills (#17),
	-- even when PoB also tags them Attack or Damage
	notMainSkillTypes = { "Buff", "Aura", "Herald" },
	-- skill types the generator can't score yet (none since #48 read minion damage)
	comingSoonTypes = { },
}
