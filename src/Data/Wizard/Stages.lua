-- Build Wizard stages. Only the wizard's own choices live here, each with its source.
-- Campaign-timed game facts are NOT stored: they come from PoB's data, so a PoB data update (e.g. PoE2 1.0) flows in.
--   * quest rewards reached: every PoB quest reward (Data/QuestRewards.lua) with AreaLevel <= the stage's areaLevel
--   * resistance penalty: PoB Config option resistancePenalty (Modules/ConfigOptions.lua), entry named by penaltyAct
--   * passive points, gem level limits, max resistance: PoB's own calculations
-- Checked 2026-12-10 by poe2-mechanics-expert (findings on issue #10) against PoE2 0.5.x / PoB 0.24.0. Acts 5 and 6 are PoE2 1.0 (#47).
return {
	patch = "0.5.x",
	-- source: user decision on #10 (2026-12-10): plan each campaign stage 2 levels above the act's highest area level
	overLevel = 2,
	-- Highest support gem tier a player can have, by the highest area level reached (PoB gives support gems no level
	-- requirement, so this is the only limit). source: user on #10 (2026-12-11), from play: Act 1 (1-15) tier 1,
	-- Act 2 (16-31) tier 2, Act 3 tier 3 from area level 33 and tier 4 at 45, Act 4 (46-53) tier 4, tier 5 from 55 (Act 5 on); user on #47 (2026-12-17) confirmed the tier table for 1.0.
	supportTiers = {
		{ areaLevel = 1, tier = 1 },
		{ areaLevel = 16, tier = 2 },
		{ areaLevel = 33, tier = 3 },
		{ areaLevel = 45, tier = 4 },
		{ areaLevel = 55, tier = 5 },
	},
	-- Which of PoB's campaign quest rewards the wizard counts. source: user decisions on #47 (2026-12-17). PoB 0.26.0 files the
	-- removed Interludes under Act 5 and still has an old Act 6 entry (Kingsmarch), and has no data for the 1.0 Acts 5 and 6, so
	-- crediting those would overstate the build (rule 7). ignoredActs are left out entirely; keep lists the ones whose reward is
	-- identical in 1.0, at their 1.0 area level. Everything else in Acts 5 and 6 is missing until PoB models it; revisit on #55.
	-- Passive points are the exception: PoB's own table is used (the guides give 4 + 4 weapon-set points in Acts 5 and 6, as PoB's
	-- 8), and PoB derives each loadout's level from the points it spends.
	questRules = {
		ignoredActs = { 5, 6 },
		keep = {
			-- source: the user's list of permanent campaign rewards (#47): Act 5, The Cisterns, Mysterious Vial: 5% increased maximum Life
			["Khari Crossing|Molten Shrine"] = { areaLevel = 55 },
			-- source: the user's list (#47): Act 5, Blighted Crypt, Gemcrust Skull: +40 to Spirit
			["Kriar Village|Lythara"] = { areaLevel = 58 },
		},
	},
	-- Defence floors are a user decision (#13). nil = not decided: the validator warns and no floor is enforced.
	defenceFloors = nil,
	stages = {
		{
			id = "act1",
			name = "Act 1",
			-- PoB QuestRewards.lua Act number; stages_data_spec checks areaLevel is that act's highest quest area level
			questAct = 1,
			-- source: Act 1 area levels 1-15 (metabot.gg, verified for 0.5.5f, via the user on #10); matches the highest
			-- Act 1 quest area level in PoB's QuestRewards.lua (Ogham Manor, 15)
			areaLevel = 15,
			-- source: PoB resistancePenalty entry "Act 1 (0%)"; third-party 0.5.5 table agrees (metaroad.gg defences guide)
			penaltyAct = "Act 1",
			-- source: maxroll.gg / game8 trials guides: the first Trial of Ascendancy is in Act 2
			ascendancyPoints = 0,
			-- source: user decision on #10: a new skill gem's 2 support sockets, no Jeweller's Orb yet
			supportSockets = 2,
			-- source: user decision on #10 (2026-12-11): Act 1 gear is mostly magic items, upgraded often
			itemRarity = "MAGIC",
			-- source: user decision on #10 (2026-12-11): players normally cap resistances in early maps, not the campaign
			resCapRequired = false,
		},
		-- Act 2 to Act 4 checked 2026-12-11 by poe2-mechanics-expert (findings on #18). Area levels are the highest quest
		-- area level per act in PoB's QuestRewards.lua; WorldAreas.lua tops are 1 higher (31/45/53), understated on purpose (rule 7).
		-- Penalties: poe2wiki Maximum_Resistances + guides-factory.com defences guide (0.5.x), penalty of the act you are in.
		-- Confirmed by the user on #18 (2026-12-11): -10% at the start of each act after the first, -60% at endgame.
		-- Ascendancy points: maxroll.gg Trials of Ascendancy guide. Support sockets and item rarity: user decisions on #18.
		{
			id = "act2",
			name = "Act 2",
			questAct = 2,
			-- source: Spires of Deshar, 30 (PoB QuestRewards.lua)
			areaLevel = 30,
			-- source: -10% while in Act 2
			penaltyAct = "Act 2",
			-- source: Trial of the Sekhemas (Act 2), first completion gives 2 points
			ascendancyPoints = 2,
			-- source: user decision on #18 (2026-12-11): Lesser Jeweller's Orb by Act 2
			supportSockets = 3,
			-- source: user decision on #18 (2026-12-11): rare targets from Act 2 on
			itemRarity = "RARE",
			-- source: user decision on #10 (2026-12-11): resistances capped at endgame only
			resCapRequired = false,
		},
		{
			id = "act3",
			name = "Act 3",
			questAct = 3,
			-- source: Aggorat, 44 (PoB QuestRewards.lua)
			areaLevel = 44,
			-- source: -20% while in Act 3
			penaltyAct = "Act 3",
			-- source: Trial of Chaos (Act 3) gives points 3-4
			ascendancyPoints = 4,
			-- source: user decision on #18 (2026-12-11): Greater Jeweller's Orb by Act 3
			supportSockets = 4,
			-- source: user decision on #18 (2026-12-11)
			itemRarity = "RARE",
			-- source: user decision on #10 (2026-12-11)
			resCapRequired = false,
		},
		{
			id = "act4",
			name = "Act 4",
			questAct = 4,
			-- source: Halls Of The Dead, 52 (PoB QuestRewards.lua)
			areaLevel = 52,
			-- source: -30% while in Act 4
			penaltyAct = "Act 4",
			-- source: no Act 4 ascendancy trial (maxroll.gg); Trial of the Ancestors gives weapon-set points, not ascendancy
			ascendancyPoints = 4,
			-- source: user decision on #18 (2026-12-11)
			supportSockets = 4,
			-- source: user decision on #18 (2026-12-11)
			itemRarity = "RARE",
			-- source: user decision on #10 (2026-12-11)
			resCapRequired = false,
		},
		-- PoE2 1.0 removed the Interludes and added Acts 5 and 6. Values confirmed by the user on #47 (2026-12-17).
		-- questAct is unset on purpose: PoB 0.26.0 has no quest data for the new acts (it still files the old Interludes under
		-- Act 5), so stages_data_spec skips the area-level check for them. Revisit on #55.
		{
			id = "act5",
			name = "Act 5",
			-- source: poe2db.tw/us/Act_5 (highest area level 60), confirmed by the user on #47
			areaLevel = 60,
			-- source: PoB resistancePenalty entry "Act 5 (-40%)", confirmed by the user on #47
			penaltyAct = "Act 5",
			-- source: user on #47 (ascendancy table): 4 points through Act 5
			ascendancyPoints = 4,
			-- source: user on #47: 4 support sockets in Act 5
			supportSockets = 4,
			-- source: user decision on #18 (2026-12-11)
			itemRarity = "RARE",
			-- source: user decision on #10 (2026-12-11)
			resCapRequired = false,
		},
		{
			id = "act6",
			name = "Act 6",
			-- source: poe2db.tw/us/Act_6 (highest area level 65), confirmed by the user on #47
			areaLevel = 65,
			-- source: PoB resistancePenalty entry "Act 6 (-50%)", confirmed by the user on #47
			penaltyAct = "Act 6",
			-- source: user on #47 (ascendancy table): 4 points through Act 6
			ascendancyPoints = 4,
			-- source: user on #47: 4 support sockets in Act 6; the fifth comes with Perfect Jeweller's Orbs at area level 65+ (endgame)
			supportSockets = 4,
			-- source: user decision on #18 (2026-12-11)
			itemRarity = "RARE",
			-- source: user decision on #10 (2026-12-11)
			resCapRequired = false,
		},
		{
			id = "endgame",
			name = "Endgame",
			-- design choice: level 90 is where gem level 20 becomes usable (PoB skill data levelRequirement, e.g. Data/Skills/act_int.lua)
			charLevel = 90,
			-- whole campaign done: every quest reward reached
			areaLevel = math.huge,
			-- source: PoB resistancePenalty entry "Endgame (-60%)" (its default); maxroll and metaroad agree on -60
			penaltyAct = "Endgame",
			-- source: PoB Build.lua ascMax = 8 (4 trials x 2 points)
			ascendancyPoints = 8,
			-- source: user decision on #10: a bought Perfect Jeweller's Orb (sets support sockets to 5, the maximum)
			supportSockets = 5,
			-- source: user decision on #10 (2026-12-11): rares from the endgame on
			itemRarity = "RARE",
			-- source: CLAUDE.md rule 4, as changed by the user on #10 (2026-12-11): resistances must be capped at endgame
			resCapRequired = true,
		},
	},
}
