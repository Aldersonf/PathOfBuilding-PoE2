-- Build Wizard stages. Only the wizard's own choices live here, each with its source.
-- Campaign-timed game facts are NOT stored: they come from PoB's data, so a PoB data update (e.g. PoE2 1.0) flows in.
--   * quest rewards reached: every PoB quest reward (Data/QuestRewards.lua) with AreaLevel <= the stage's areaLevel
--   * resistance penalty: PoB Config option resistancePenalty (Modules/ConfigOptions.lua), entry named by penaltyAct
--   * passive points, gem level limits, max resistance: PoB's own calculations
-- Checked 2026-12-10 by poe2-mechanics-expert (findings on issue #10) against PoE2 0.5.x / PoB 0.24.0.
return {
	patch = "0.5.x",
	-- source: user decision on #10 (2026-12-10): plan each campaign stage 2 levels above the act's highest area level
	overLevel = 2,
	-- Highest support gem tier a player can have, by the highest area level reached (PoB gives support gems no level
	-- requirement, so this is the only limit). source: user on #10 (2026-12-11), from play: Act 1 (1-15) tier 1,
	-- Act 2 (16-31) tier 2, Act 3 tier 3 from area level 33 and tier 4 at 45, Act 4 (46-53) tier 4, Interludes tier 5 from 55.
	supportTiers = {
		{ areaLevel = 1, tier = 1 },
		{ areaLevel = 16, tier = 2 },
		{ areaLevel = 33, tier = 3 },
		{ areaLevel = 45, tier = 4 },
		{ areaLevel = 55, tier = 5 },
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
		-- Act 2 to Interludes checked 2026-12-11 by poe2-mechanics-expert (findings on #18). Area levels are the highest quest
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
		-- 0.5.x only: PoE2 1.0.0 (2026-12-11) removes the Interludes and adds Acts 5 and 6. Replace in the 1.0 patch refresh.
		{
			id = "interludes",
			name = "Interludes",
			-- PoB QuestRewards.lua files the Interlude quests under Act 5 (WorldAreas.lua says act 6)
			questAct = 5,
			-- source: Wolvenhold, 64 (PoB QuestRewards.lua); waypost.gg: the Interludes take you to level 65
			areaLevel = 64,
			-- source: -50% at area levels 60-64; PoB names that step "Act 6"
			penaltyAct = "Act 6",
			-- source: points 5-6 need a level 60+ Djinn Barya, which is not guaranteed, so 4 (rule 7)
			ascendancyPoints = 4,
			-- source: user decision on #18 (2026-12-11): Perfect Jeweller's Orb by the Interludes
			supportSockets = 5,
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
