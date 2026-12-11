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
function Score.Gain(stats, current, style)
	local defence = style and style.defence or "ehp"
	return Solver.score.damage * relative(stats.dps, current.dps) + Solver.score.defence * relative(stats[defence], current[defence])
end

-- The hard constraints the gear must meet (CLAUDE.md rule 4): resistance below the cap and attributes below requirements.
function Score.Deficit(stats)
	local total = 0
	for _, missing in pairs(stats.missingRes) do
		total = total + missing
	end
	for _, short in pairs(stats.attributeShort) do
		total = total + short
	end
	return total
end

return Score
