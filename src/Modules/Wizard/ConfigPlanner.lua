-- Build Wizard: Configuration tab per stage (see .claude/skills/config-planning). Every option stays at PoB's default except:
--   * campaign quest rewards: on only once the stage has reached the quest's area (the one approved exception to rule 7,
--     user, 2026-12-10, #10); reward choices are picked for the build by PoB score
--   * the elemental resistance penalty of the stage's campaign progress (rule 4: res capped after that stage's penalty)
local Adapter = LoadModule("Modules/Wizard/PoBAdapter")
local Score = LoadModule("Modules/Wizard/Score")

local ConfigPlanner = { }

-- Sets the campaign progress of a stage. Reward choices start at "None" until ChooseQuestRewards picks them.
function ConfigPlanner.SetCampaign(build, stage)
	for _, quest in ipairs(Adapter.QuestRewardOptions(build)) do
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
	for _, quest in ipairs(Adapter.QuestRewardOptions(build)) do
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
			if Score.Gain(bestStats, start, style) > 0 or Score.Deficit(bestStats) < Score.Deficit(start) then
				table.insert(whys, string.format("%s: take \"%s\" (%+.0f%% damage, %+.0f%% effective health).", quest.label,
					text, Score.Percent(bestStats.dps, start.dps), Score.Percent(bestStats.ehp, start.ehp)))
			else
				table.insert(whys, string.format("%s: PoB shows no difference between the choices for this build, so take whichever you like (set to \"%s\").",
					quest.label, text))
			end
		end
	end
	return whys
end

return ConfigPlanner
