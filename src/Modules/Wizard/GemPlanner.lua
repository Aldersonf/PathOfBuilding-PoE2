-- Build Wizard: the main skill and its supports for one stage. Supports are picked one socket at a time by PoB score;
-- a support that PoB shows no gain for is never socketed.
local Adapter = LoadModule("Modules/Wizard/PoBAdapter")
local Score = LoadModule("Modules/Wizard/Score")

local GemPlanner = { }

-- Adds the main skill at the highest level the character can use. Returns the group index and a "why" line.
function GemPlanner.AddMainSkill(build, skillName, charLevel)
	local gemId = assert(Adapter.FindGem(build, skillName), "no skill gem named " .. tostring(skillName))
	local level = Adapter.GemLevelFor(build, gemId, charLevel)
	local group = Adapter.AddSkillGroup(build, { { gemId = gemId, level = level } }, { label = "Main skill", main = true })
	return group, string.format("%s level %d: the highest gem level a level %d character can use.", skillName, level, charLevel)
end

-- Fills up to `sockets` support sockets. Returns "why" lines.
function GemPlanner.AddSupports(build, group, sockets, style)
	local whys, usedFamilies = { }, { }
	local candidates = Adapter.SupportGemList(build)
	for _ = 1, sockets do
		local evaluate, current = Adapter.Evaluator(build)
		local best
		for _, support in ipairs(candidates) do
			local clash = support.used
			for _, family in ipairs(support.families) do
				clash = clash or usedFamilies[family]
			end
			if not clash then
				local stats = Adapter.TryGem(build, evaluate, group, support.gemId, 1)
				local gain = Score.Gain(stats, current, style)
				if gain > 0 and (not best or gain > best.gain) then
					best = { support = support, gain = gain, stats = stats }
				end
			end
		end
		if not best then
			break
		end
		Adapter.AddGemToGroup(build, group, best.support.gemId, 1)
		best.support.used = true
		for _, family in ipairs(best.support.families) do
			usedFamilies[family] = true
		end
		table.insert(whys, string.format("%s: %+.0f%% damage, %+.0f%% effective health in PoB.", best.support.name,
			Score.Percent(best.stats.dps, current.dps), Score.Percent(best.stats.ehp, current.ehp)))
	end
	return whys
end

return GemPlanner
