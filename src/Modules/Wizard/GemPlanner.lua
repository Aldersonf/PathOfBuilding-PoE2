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
	return group, string.format("%s at gem level %d (the highest a level %d character can use).", skillName, level, charLevel)
end

-- Fills up to `sockets` support sockets with supports of tier <= maxTier. Returns "why" lines and the picks { name, tier }.
function GemPlanner.AddSupports(build, group, sockets, maxTier, style)
	local whys, picks, usedFamilies = { }, { }, { }
	local candidates = Adapter.SupportGemList(build)
	for _ = 1, sockets do
		local evaluate, current = Adapter.Evaluator(build)
		local best
		for _, support in ipairs(candidates) do
			local clash = support.used
			for _, family in ipairs(support.families) do
				clash = clash or usedFamilies[family]
			end
			if not clash and support.tier <= maxTier then
				local stats = Adapter.TryGem(build, evaluate, group, support.gemId, 1)
				local gain = Score.Gain(stats, current, style)
				-- spirit budget (CLAUDE.md rule 4): a support that reserves more spirit than the character has is never socketed
				if gain > 0 and stats.spiritShort <= current.spiritShort and (not best or gain > best.gain) then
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
		table.insert(whys, string.format("%s %s", best.support.name, Score.Effect(best.stats, current)))
		table.insert(picks, { name = best.support.name, tier = best.support.tier })
	end
	return whys, picks
end

return GemPlanner
