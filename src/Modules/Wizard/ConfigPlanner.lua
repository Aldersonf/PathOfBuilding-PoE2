-- Build Wizard: Configuration tab per stage (see .claude/skills/config-planning). Every option stays at PoB's default except:
--   * campaign quest rewards: on only once the stage has reached the quest's area (the one approved exception to rule 7,
--     user, 2026-12-10, #10); reward choices are picked for the build by PoB score
--   * the elemental resistance penalty of the stage's campaign progress (rule 4: res capped after that stage's penalty)
local Adapter = LoadModule("Modules/Wizard/PoBAdapter")
local Score = LoadModule("Modules/Wizard/Score")
local Stages = LoadModule("Data/Wizard/Stages")

local ConfigPlanner = { }

-- Sets the campaign progress of a stage. Reward choices start at "None" until ChooseQuestRewards picks them.
function ConfigPlanner.SetCampaign(build, stage)
	for _, quest in ipairs(Adapter.QuestRewardOptions(build, Stages.ignoredQuestActs)) do
		if quest.choices then
			Adapter.SetConfig(build, quest.var, "None")
		else
			Adapter.SetConfig(build, quest.var, quest.areaLevel <= stage.areaLevel)
		end
	end
	Adapter.SetResistancePenalty(build, stage.penaltyAct)
end

-- For each reward choice the stage has reached, always takes an option (a reward is free; user, #10): the one PoB scores
-- best (resistance and attribute needs first). When PoB shows no difference, the first is set and Notes say any will do.
-- Returns "why" lines.
function ConfigPlanner.ChooseQuestRewards(build, stage, style)
	local whys = { }
	for _, quest in ipairs(Adapter.QuestRewardOptions(build, Stages.ignoredQuestActs)) do
		if quest.choices and quest.areaLevel <= stage.areaLevel then
			local _, start = Adapter.Evaluator(build)
			local best, bestStats
			for _, choice in ipairs(quest.choices) do
				if choice ~= "None" then
					Adapter.SetConfig(build, quest.var, choice)
					local _, stats = Adapter.Evaluator(build)
					if not best or Score.Deficit(stats) < Score.Deficit(bestStats)
						or (Score.Deficit(stats) == Score.Deficit(bestStats) and Score.Gain(stats, bestStats, style) > 0) then
						best, bestStats = choice, stats
					end
				end
			end
			Adapter.SetConfig(build, quest.var, best)
			local text = (best:gsub("\n%s*", ", "))
			local act, area = quest.label:match("^(.-): (.*)$")
			if Score.Gain(bestStats, start, style) > 0 or Score.Deficit(bestStats) < Score.Deficit(start) then
				table.insert(whys, string.format("%s quest reward (%s): take \"%s\" %s.", act, area, text, Score.Effect(bestStats, start)))
			else
				table.insert(whys, string.format("%s quest reward (%s): any choice is fine, PoB shows no difference for this character. The loadout uses \"%s\".",
					act, area, text))
			end
		end
	end
	return whys
end

-- Evidence for every config option that differs from PoB's default (config-planning skill). Returns records
-- { option, value, source } for what the stage explains, and the options nothing explains (must be empty to ship).
-- Only the stage's campaign progress is a source so far: PoB 0.24.0 parses no charge generators or other "gain X"
-- modifiers, so no tree, gem or item source can be proven yet and every other option stays at PoB's default.
function ConfigPlanner.Evidence(build, stage)
	local quests = { }
	for _, quest in ipairs(Adapter.QuestRewardOptions(build, Stages.ignoredQuestActs)) do
		quests[quest.var] = quest
	end
	local records, unproven = { }, { }
	for _, option in ipairs(Adapter.ConfigDeviations(build)) do
		local quest = quests[option.var]
		local source
		if option.var == "resistancePenalty" then
			source = "the resistance penalty in " .. stage.penaltyAct
		elseif quest then
			local reached = quest.areaLevel <= stage.areaLevel
			-- a reached reward is taken (a choice is set), an unreached one is off / "None"
			local taken = option.value ~= "None" and option.value ~= false
			if taken == reached then
				source = reached and "quest reward reached by the end of " .. stage.name or "quest reward not reached yet"
			end
		end
		if source then
			table.insert(records, { option = option.var, value = option.value, source = source })
		else
			table.insert(unproven, option.var .. " = " .. tostring(option.value))
		end
	end
	return records, unproven
end

return ConfigPlanner
