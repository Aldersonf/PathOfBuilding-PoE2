-- Build Wizard: the main skill and its supports for one stage. Supports are picked one socket at a time by PoB score;
-- a support that PoB shows no gain for is never socketed.
local Adapter = LoadModule("Modules/Wizard/PoBAdapter")
local Score = LoadModule("Modules/Wizard/Score")
local Solver = LoadModule("Data/Wizard/Solver")
local Supported = LoadModule("Data/Wizard/Supported")

local GemPlanner = { }

-- Adds the main skill at the highest level the character can use. Returns the group index.
function GemPlanner.AddMainSkill(build, skillName, charLevel)
	local gemId = assert(Adapter.FindGem(build, skillName), "no skill gem named " .. tostring(skillName))
	return Adapter.AddSkillGroup(build, { { gemId = gemId, level = Adapter.GemLevelFor(build, gemId, charLevel) } }, { label = "Main skill", main = true })
end

-- If the character can't use the main skill in `group` yet, a temp skill takes its place (leveling-plan). Call it with the
-- stage's weapon equipped, so attack temp skills are compared by real DPS. Returns a "why" line and the temp skill's name (or nil).
function GemPlanner.UseTempSkillIfNeeded(build, group, skillName, charLevel)
	local gemId = assert(Adapter.FindGem(build, skillName), "no skill gem named " .. tostring(skillName))
	local level = Adapter.GemLevelFor(build, gemId, charLevel)
	local unlockLevel = Adapter.SkillInfo(build, gemId).unlockLevel
	if unlockLevel <= charLevel then
		return string.format("%s at gem level %d (the highest a level %d character can use).", skillName, level, charLevel)
	end
	local temp = GemPlanner.PickTempSkill(build, group, skillName, charLevel)
	if not temp then
		error(string.format("%s needs character level %d, and no other skill with the same weapon can stand in for it before then.", skillName, unlockLevel), 0)
	end
	local tempLevel = Adapter.GemLevelFor(build, temp.gemId, charLevel)
	Adapter.SetGroupSkill(build, group, temp.gemId, tempLevel)
	return string.format("%s at gem level %d, for now. %s needs character level %d, so use %s until then: it uses the same weapon and is the closest match.",
		temp.name, tempLevel, skillName, unlockLevel, temp.name), temp.name
end

-- Can this skill (an Adapter.SkillInfo) carry a build as the main or temp skill? By PoB skill types (Supported.lua).
function GemPlanner.IsMainSkill(skill)
	local function any(names)
		for _, name in ipairs(names) do
			if skill.types[name] then
				return true
			end
		end
		return false
	end
	return any(Supported.mainSkillTypes) and not any(Supported.notMainSkillTypes)
end

local function shared(a, b, names)
	local count = 0
	for _, name in ipairs(names) do
		if a[name] and b[name] then
			count = count + 1
		end
	end
	return count
end

-- Same weapon type (leveling-plan hard rule): both need no weapon (e.g. spells), or they share a weapon type.
local function sameWeapon(wanted, candidate)
	if not wanted.weaponTypes or not candidate.weaponTypes then
		return not wanted.weaponTypes and not candidate.weaponTypes
	end
	for name in pairs(wanted.weaponTypes) do
		if candidate.weaponTypes[name] then
			return true
		end
	end
	return false
end

-- Temp skill for a stage where the main skill isn't usable yet: a skill usable at charLevel with the main skill's weapon
-- type, ranked by shared damage types, then shared delivery, then PoB DPS (Solver.tempSkill). `group` holds the main skill
-- slot to try candidates in. Only skills that pass IsMainSkill count. Returns the picked skill info or nil.
function GemPlanner.PickTempSkill(build, group, mainName, charLevel)
	local wanted = Adapter.SkillInfo(build, assert(Adapter.FindGem(build, mainName), "no skill gem named " .. tostring(mainName)))
	local evaluate = Adapter.Evaluator(build)
	local best
	for _, candidate in ipairs(Adapter.SkillGemList(build)) do
		if candidate.unlockLevel <= charLevel and candidate.name ~= mainName and GemPlanner.IsMainSkill(candidate) and sameWeapon(wanted, candidate) then
			local key = { shared(wanted.types, candidate.types, Solver.tempSkill.damageTypes), shared(wanted.types, candidate.types, Solver.tempSkill.deliveryTypes) }
			if not best or key[1] > best.key[1] or (key[1] == best.key[1] and key[2] >= best.key[2]) then
				local stats = Adapter.TrySkill(build, evaluate, group, candidate.gemId, Adapter.GemLevelFor(build, candidate.gemId, charLevel))
				if not best or key[1] > best.key[1] or key[2] > best.key[2] or stats.dps > best.stats.dps then
					best = { info = candidate, key = key, stats = stats }
				end
			end
		end
	end
	return best and best.info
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
