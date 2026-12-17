-- Quest rewards per stage: the approved rule-7 exception (#10). Reached rewards are all taken; nothing later is.
local Adapter = LoadModule("Modules/Wizard/PoBAdapter")
local ConfigPlanner = LoadModule("Modules/Wizard/ConfigPlanner")
local Stages = LoadModule("Data/Wizard/Stages")

describe("Wizard config planner: quest rewards", function()
	before_each(function()
		newBuild()
		Adapter.SetClass(build, "Sorceress", "Stormweaver")
		Adapter.AddSkillGroup(build, { { gemId = Adapter.FindGem(build, "Spark"), level = 1 } }, { main = true })
	end)

	for _, stage in ipairs(Stages.stages) do
		it(stage.name .. ": every reached reward is taken (choices never left on None), later ones are off", function()
			ConfigPlanner.SetCampaign(build, stage)
			local whys = ConfigPlanner.ChooseQuestRewards(build, stage)
			local reachedChoices = 0
			for _, quest in ipairs(Adapter.QuestRewardOptions(build, Stages.questRules)) do
				local value = Adapter.GetConfig(build, quest.var)
				local reached = quest.areaLevel <= stage.areaLevel
				if quest.choices then
					if reached then
						reachedChoices = reachedChoices + 1
						assert.are_not.equal("None", value, quest.label)
					else
						assert.are.equal("None", value, quest.label)
					end
				else
					assert.are.equal(reached, value, quest.label)
				end
			end
			assert.are.equal(reachedChoices, #whys, "one Notes line per reward choice")
			local records, unproven = ConfigPlanner.Evidence(build, stage)
			assert.are.same({ }, unproven)
			assert.are.equal(#Adapter.ConfigDeviations(build), #records, "one evidence record per non-default option")
		end)

		it(stage.name .. ": an option nothing in the build provides is reported as unproven", function()
			ConfigPlanner.SetCampaign(build, stage)
			Adapter.SetConfig(build, "usePowerCharges", true)
			local _, unproven = ConfigPlanner.Evidence(build, stage)
			assert.are.same({ "usePowerCharges = true" }, unproven)
		end)
	end
end)

describe("Wizard config planner: quests outside 1.0 (#47)", function()
	it("leaves the old Interlude and Act 6 quests out, and keeps the two Act 5 rewards at their 1.0 levels", function()
		newBuild()
		local byLabel = { }
		for _, quest in ipairs(Adapter.QuestRewardOptions(build, Stages.questRules)) do
			byLabel[quest.label] = quest
			assert.is_nil(quest.var:find("Wolvenhold"), quest.var)
			assert.is_nil(quest.var:find("Qimah"), quest.var)
		end
		assert.are.equal(55, byLabel["Interlude 2: Khari Crossing"].areaLevel)
		assert.are.equal(58, byLabel["Interlude 3: Kriar Village"].areaLevel)
		-- passive points stay PoB's own: PoB derives each loadout's level from them
		local expected = 66
		for _, quest in ipairs(data.questRewards) do
			if quest.questPoints and quest.AreaLevel <= 65 then
				expected = expected + quest.questPoints
			end
		end
		assert.are.equal(expected, Adapter.PassivePointBudget(build, 67, 65))
	end)
end)
