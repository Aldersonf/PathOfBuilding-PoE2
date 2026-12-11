-- Build Wizard: the Notes page. Plain English for a new player; every choice says why (CLAUDE.md rule 6).
local Version = LoadModule("Modules/Wizard/Version")
local Solver = LoadModule("Data/Wizard/Solver")
local Score = LoadModule("Modules/Wizard/Score")

local Explain = { }

local function line(lines, text, ...)
	table.insert(lines, select("#", ...) > 0 and string.format(text, ...) or text)
end

function Explain.Notes(input, results)
	local lines = { }
	line(lines, "Build Wizard %s: %s (%s), main skill %s, trade league %s.", Version.version, input.class, input.ascendancy, input.skill, input.league or "not chosen")
	line(lines, "Each stage is a loadout: pick it from the loadout list at the top of PoB.")
	line(lines, "Items are targets: look for or craft items like these. They assume the lowest roll of every mod.")
	for _, result in ipairs(results) do
		local stats = result.stats
		line(lines, "")
		line(lines, "== %s ==", result.title)
		line(lines, "Life %d, Energy Shield %d, %s damage per second %.0f.", stats.life, stats.energyShield, input.skill, stats.dps)
		line(lines, "Resistances: fire %d%%, cold %d%%, lightning %d%%, chaos %d%%.", stats.resist.Fire, stats.resist.Cold, stats.resist.Lightning, stats.resist.Chaos)
		local short = { }
		for _, element in ipairs({ "Fire", "Cold", "Lightning" }) do
			if stats.missingRes[element] > 0 then
				table.insert(short, element:lower())
			end
		end
		if #short > 0 then
			line(lines, "Warning: %s resistance below the cap. That's normal in the campaign: improve it as you find better gear, and cap it in early maps.", table.concat(short, ", "))
		end
		line(lines, "No minimum life is set yet, so none is enforced.")
		for _, other in ipairs(result.alternatives or { }) do
			line(lines, "Defence: built around %s. PoB also tried %s: that version had %+.0f%% damage and %+.0f%% effective health, so it wasn't kept.",
				result.style.name, other.style.name, Score.Percent(other.stats.dps, stats.dps), Score.Percent(other.stats.ehp, stats.ehp))
		end
		line(lines, "")
		line(lines, "Skill: %s", result.skillWhy)
		for _, why in ipairs(result.supportWhys) do
			line(lines, "Support %s", why)
		end
		line(lines, "")
		line(lines, "Passive tree: %d of %d points used.", result.pointsUsed, result.budget)
		if result.pointsUsed < result.budget then
			line(lines, "The rest showed no gain in PoB, so they are left for you to spend.")
		end
		for _, pick in ipairs(result.treePicks) do
			line(lines, "  %s", pick.name)
		end
		for _, pick in ipairs(result.ascendancyPicks) do
			line(lines, "  Ascendancy: %s", pick.name)
		end
		line(lines, "")
		line(lines, "Gear (%s items, level requirement %d or less):", result.stage.itemRarity == "MAGIC" and "magic" or "rare", result.level)
		for _, slot in ipairs(Solver.gear.slots) do
			local plan = result.gear[slot]
			if plan then
				line(lines, "  %s: %s", slot, plan.baseName)
				for _, why in ipairs(plan.why) do
					line(lines, "    %s", why)
				end
			end
		end
		for _, why in ipairs(result.questWhys) do
			line(lines, "Quest reward %s", why)
		end
	end
	return table.concat(lines, "\n")
end

return Explain
