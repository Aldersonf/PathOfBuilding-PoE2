-- Build Wizard: target rare items for one stage (see .claude/skills/gear-generation). Crude Phase 1 version:
--   1. a base per slot, picked by PoB score of the base with its single best affix
--   2. hard constraints: resistance and attribute affixes until PoB shows no missing resistance or attribute (rule 4)
--   3. remaining affix room filled with whatever PoB scores best
-- Items only use affixes that roll naturally on the base and whose level requirement fits the character (rule 3).
local Adapter = LoadModule("Modules/Wizard/PoBAdapter")
local Score = LoadModule("Modules/Wizard/Score")
local Solver = LoadModule("Data/Wizard/Solver")

local GearSolver = { }

local function hasTag(option, wanted)
	for _, tag in ipairs(option.tags) do
		if wanted[tag] then
			return true
		end
	end
	return false
end

-- A planned item: base, chosen affixes, room left.
-- plan.options (the affixes the base can roll) is built on first use: most candidate bases are only compared bare.
local function newPlan(build, baseName, charLevel, rarity)
	local prefixLimit, suffixLimit = Adapter.AffixLimits(build, baseName, rarity)
	return setmetatable({ base = baseName, baseName = Adapter.BaseName(build, baseName), rarity = rarity, limit = { Prefix = prefixLimit, Suffix = suffixLimit },
		Prefix = { }, Suffix = { }, groups = { }, why = { } }, { __index = function(plan, key)
			if key == "options" then
				rawset(plan, "options", Adapter.AffixOptions(build, baseName, charLevel))
				return plan.options
			end
		end })
end

local function ids(list)
	local result = { }
	for _, option in ipairs(list) do
		table.insert(result, option.id)
	end
	return result
end

local function textOf(build, plan, extra)
	local prefixes, suffixes = ids(plan.Prefix), ids(plan.Suffix)
	if extra then
		table.insert(extra.type == "Prefix" and prefixes or suffixes, extra.id)
	end
	return Adapter.CraftItem(build, plan.base, prefixes, suffixes, Solver.gear.affixRoll, plan.rarity)
end

local function fits(plan, option)
	return #plan[option.type] < plan.limit[option.type] and not plan.groups[option.group]
end

local function add(build, slot, plan, option, why)
	table.insert(plan[option.type], option)
	plan.groups[option.group] = true
	table.insert(plan.why, why)
	plan.text = textOf(build, plan)
	Adapter.EquipItem(build, slot, plan.text)
end

-- Best single affix for a plan: option, stats (or nil when nothing gains).
local function bestAffix(build, evaluate, current, slot, plan, style)
	local best
	for _, option in ipairs(plan.options) do
		if fits(plan, option) then
			local stats = evaluate({ slot = slot, item = textOf(build, plan, option) })
			local gain = Score.Gain(stats, current, style)
			if gain > 0 and (not best or gain > best.gain) then
				best = { option = option, stats = stats, gain = gain }
			end
		end
	end
	return best
end

-- Best base for one slot by PoB score, bare or (weapon slots) with its best single affix; ties broken by the best affix.
-- Equips it and returns its plan (nil if the slot has no candidate).
local function equipBestBase(build, slot, charLevel, rarity, style, onlyType)
	do
		local evaluate, current = Adapter.Evaluator(build)
		local tied, bestBare = { }, nil
		for _, baseName in ipairs(Adapter.BaseCandidates(build, slot, charLevel, Solver.gear.excludedBaseTags, onlyType)) do
			local plan = newPlan(build, baseName, charLevel, rarity)
			local gain = Score.Gain(evaluate({ slot = slot, item = textOf(build, plan) }), current, style)
			if Solver.gear.lookaheadSlots[slot] then
				local top = bestAffix(build, evaluate, current, slot, plan, style)
				gain = math.max(gain, top and top.gain or 0)
			end
			if not bestBare or gain > bestBare then
				tied, bestBare = { plan }, gain
			elseif gain == bestBare then
				table.insert(tied, plan)
			end
		end
		local best = tied[1] and { plan = tied[1], gain = -math.huge }
		if #tied > 1 and not Solver.gear.lookaheadSlots[slot] then
			for _, plan in ipairs(tied) do
				local top = bestAffix(build, evaluate, current, slot, plan, style)
				local gain = top and top.gain or 0
				if gain > best.gain then
					best = { plan = plan, gain = gain }
				end
			end
		end
		if best then
			best.plan.text = textOf(build, best.plan)
			Adapter.EquipItem(build, slot, best.plan.text)
			return best.plan
		end
	end
end

-- Equips bare weapon bases before supports and the tree are chosen: an attack does no damage without its weapon, so
-- otherwise every support and damage node would score 0 for it. Solve re-picks the weapons with the full build later.
-- weaponTypes ({ [slot] = base type }, optional) limits a weapon slot to that type: the type only changes at the temp-skill swap.
function GearSolver.EquipWeaponBases(build, charLevel, rarity, style, weaponTypes)
	for _, slot in ipairs(Solver.gear.slots) do
		if Solver.gear.lookaheadSlots[slot] then
			equipBestBase(build, slot, charLevel, rarity, style, weaponTypes and weaponTypes[slot])
		end
	end
end

-- Solves every slot for the active loadout. rarity: "MAGIC" or "RARE" items. resCapRequired: missing resistance is an error
-- (endgame); otherwise resistance gets gear room first as far as it goes (campaign, CLAUDE.md rule 4 as changed on #10).
-- Attribute requirements are always required. Returns { [slot] = plan } (plan.text is the equipped item, plan.why its reasons).
function GearSolver.Solve(build, charLevel, rarity, resCapRequired, style, weaponTypes)
	local plans = { }

	-- 1. bases
	for _, slot in ipairs(Solver.gear.slots) do
		plans[slot] = equipBestBase(build, slot, charLevel, rarity, style, weaponTypes and weaponTypes[slot])
	end

	-- 2. needs before score: first what the stage requires (attributes always, resistances where resCapRequired), then on
	-- campaign stages as much resistance as the remaining room allows
	local function shortfalls(stats, withAttributes, withRes)
		local list = { }
		for element, missing in pairs(withRes and stats.missingRes or { }) do
			list[element:lower() .. " resistance"] = missing
		end
		for attribute, short in pairs(withAttributes and stats.attributeShort or { }) do
			list[attribute] = short
		end
		return list
	end
	local function total(list)
		local sum, squares = 0, 0
		for _, value in pairs(list) do
			sum, squares = sum + value, squares + value * value
		end
		return sum, squares
	end
	local function meet(withAttributes, withRes, required)
		local tags = { resistance = withRes or nil, attribute = withAttributes or nil }
		while true do
			local evaluate, current = Adapter.Evaluator(build)
			local deficit = total(shortfalls(current, withAttributes, withRes))
			if deficit == 0 then
				return
			end
			local best
			for _, slot in ipairs(Solver.gear.slots) do
				local plan = plans[slot]
				for _, option in ipairs(plan and plan.options or { }) do
					if fits(plan, option) and hasTag(option, tags) then
						local left, squares = total(shortfalls(evaluate({ slot = slot, item = textOf(build, plan, option) }), withAttributes, withRes))
						local reduced = deficit - left
						-- ties go to the biggest gap (least sum of squares left), so resistance is spread evenly
						if reduced > 0 and (not best or reduced > best.reduced or (reduced == best.reduced and squares < best.squares)) then
							best = { slot = slot, option = option, reduced = reduced, squares = squares }
						end
					end
				end
			end
			if not best then
				if not required then
					return -- campaign resistance: all the room the gear has is used; Notes show what's left
				end
				local missing = { }
				for name, value in pairs(shortfalls(current, withAttributes, withRes)) do
					if value > 0 then
						table.insert(missing, string.format("%s %d short", name, value))
					end
				end
				table.sort(missing)
				error("the gear can't reach the requirements at level " .. charLevel .. ": " .. table.concat(missing, ", "), 0)
			end
			add(build, best.slot, plans[best.slot], best.option, best.option.text
				.. (hasTag(best.option, { resistance = true }) and " (for resistance)" or " (needed to meet item and gem requirements)"))
		end
	end
	meet(true, resCapRequired, true)
	if not resCapRequired then
		meet(false, true, false)
	end

	-- 3. fill the remaining affix room by score
	for _, slot in ipairs(Solver.gear.slots) do
		local plan = plans[slot]
		while plan do
			local evaluate, current = Adapter.Evaluator(build)
			local best = bestAffix(build, evaluate, current, slot, plan, style)
			if not best then
				break
			end
			add(build, slot, plan, best.option, best.option.text .. " " .. Score.Effect(best.stats, current))
		end
	end
	return plans
end

return GearSolver
