-- Build Wizard: how much better one set of stats is than another. Damage and defence are compared as relative gains
-- ("+5% damage" vs "+5% effective health"), weighted by Data/Wizard/Solver.lua.
local Solver = LoadModule("Data/Wizard/Solver")

local Score = { }

local function relative(new, old)
	if old > 0 then
		return new / old - 1
	end
	return new > 0 and 1 or 0 -- from nothing to something counts as doubling
end

-- Relative change in percent, for the Notes.
function Score.Percent(new, old)
	return relative(new, old) * 100
end

-- style: one of Solver.defenceStyles; its `defence` names the stat that counts as defence (default: effective health)
-- "(+12% damage, +4% effective health)" for the Notes; parts that round to 0 are left out.
function Score.Effect(stats, before)
	local parts = { }
	local damage, health = Score.Percent(stats.dps, before.dps), Score.Percent(stats.ehp, before.ehp)
	if math.floor(math.abs(damage) + 0.5) > 0 then
		table.insert(parts, string.format("%+.0f%% damage", damage))
	end
	if math.floor(math.abs(health) + 0.5) > 0 then
		table.insert(parts, string.format("%+.0f%% effective health", health))
	end
	return #parts > 0 and "(" .. table.concat(parts, ", ") .. ")" or "(a small gain in PoB)"
end

function Score.Gain(stats, current, style)
	local defence = style and style.defence or "ehp"
	return Solver.score.damage * relative(stats.dps, current.dps) + Solver.score.defence * relative(stats[defence], current[defence])
end

-- The hard constraints the gear must meet (CLAUDE.md rule 4): resistance below the cap, attributes below requirements
-- and spirit reserved beyond the character's spirit.
function Score.Deficit(stats)
	local total = 0
	for _, missing in pairs(stats.missingRes) do
		total = total + missing
	end
	for _, short in pairs(stats.attributeShort) do
		total = total + short
	end
	return total + stats.spiritShort
end

return Score
