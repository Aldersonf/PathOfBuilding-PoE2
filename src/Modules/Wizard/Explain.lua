-- Build Wizard: the Notes page. Plain English for a new player; every choice says why (CLAUDE.md rule 6).
local Version = LoadModule("Modules/Wizard/Version")
local Solver = LoadModule("Data/Wizard/Solver")
local Score = LoadModule("Modules/Wizard/Score")

local Explain = { }

local function line(lines, text, ...)
	table.insert(lines, select("#", ...) > 0 and string.format(text, ...) or text)
end

-- Slot names as a player reads them; PoB's own names stay in the loadout.
local SLOT_NAMES = { ["Weapon 1"] = "Main hand", ["Weapon 2"] = "Off hand" }

function Explain.Notes(input, results)
	local lines = { }
	line(lines, "Build Wizard %s: %s (%s), main skill %s, trade league %s.", Version.version, input.class, input.ascendancy, input.skill, input.league or "not chosen")
	if input.picked then
		line(lines, "Ascendancy: %s, picked for you. PoB compared the endgame of every %s ascendancy (see the Endgame section).", input.ascendancy, input.class)
	end
	line(lines, "")
	line(lines, "Start here:")
	line(lines, "  1) In the loadout dropdown at the top of the window, choose \"%s\".", results[1].title)
	if results[1].tempSkill then
		local switch
		for _, result in ipairs(results) do
			switch = switch or (not result.tempSkill and result)
		end
		line(lines, "  2) Start with %s. %s needs character level %d: from that level on, use it instead (the \"%s\" loadout already does).", results[1].tempSkill, input.skill, results[1].unlockLevel, switch.title)
	else
		line(lines, "  2) Use %s as your main skill from the start.", input.skill)
	end
	line(lines, "  3) Spend passive points on the nodes listed under \"Passive tree\". Open the Tree tab with this loadout selected: those nodes are already allocated there.")
	line(lines, "  4) Equip gear with the stats listed under \"Gear\" when you find or buy it. When your character reaches the level shown for the next loadout (for example \"%s\"), choose it from the same dropdown.", (results[2] or results[1]).title)
	line(lines, "")
	line(lines, "\"Effective health\" is how much damage you can take before dying, as PoB calculates it.")
	line(lines, "Resistances reduce the elemental damage you take (fire, cold, lightning); each has a maximum. Support gems go into your main skill's sockets and boost it.")
	line(lines, "The resistance penalty is a cut to all your resistances that the game applies during the campaign (it gets bigger with each act, and is -60% at endgame).")
	line(lines, "Gear below is a shopping list, not exact items: look for items with these stats. Numbers in brackets like (11-15)")
	line(lines, "show the possible range; the wizard planned for the lowest number, so anything in that range works.")
	for _, result in ipairs(results) do
		local stats = result.stats
		line(lines, "")
		line(lines, "== %s ==", result.title)
		line(lines, "Aim to look like this by level %d.", result.level)
		local skill = result.tempSkill or input.skill
		line(lines, "Life %d, Energy Shield %d, %s damage per second %.0f.", stats.life, stats.energyShield, skill, stats.dps)
		line(lines, "Resistances: fire %d%% / %d%%, cold %d%% / %d%%, lightning %d%% / %d%% (current / maximum), chaos %d%%.",
			stats.resist.Fire, stats.resCap.Fire, stats.resist.Cold, stats.resCap.Cold, stats.resist.Lightning, stats.resCap.Lightning, stats.resist.Chaos)
		local short = { }
		for _, element in ipairs({ "Fire", "Cold", "Lightning" }) do
			if stats.missingRes[element] > 0 then
				table.insert(short, element:lower())
			end
		end
		if #short > 0 then
			line(lines, "Your %s resistance is below the maximum. That's normal during the campaign: raise it as you find better gear,", (table.concat(short, ", "):gsub(", ([%a]+)$", " and %1")))
			line(lines, "and get all three to the maximum once you reach endgame maps.")
		end
		for _, other in ipairs(result.alternatives or { }) do
			local tried = other.ascendancy == input.ascendancy and other.style.name or other.ascendancy .. " built around " .. other.style.name
			line(lines, "Built as %s around %s. PoB also tried %s: that version had %+.0f%% damage and %+.0f%% effective health, so it wasn't kept.",
				input.ascendancy, result.style.name, tried, Score.Percent(other.stats.dps, stats.dps), Score.Percent(other.stats.ehp, stats.ehp))
		end
		line(lines, "")
		line(lines, "Skill: %s", result.skillWhy)
		for _, why in ipairs(result.supportWhys) do
			line(lines, "Support gem: %s. Put it in %s's sockets.", why, skill)
		end
		line(lines, "")
		line(lines, "Passive tree: %d of %d points used.", result.pointsUsed, result.budget)
		if result.weaponSetPoints > 0 then
			-- #26 policy A: PoB counts these as ordinary points; the game may only allow them on weapon-set nodes (not confirmed)
			line(lines, "%d of these points come from quest rewards that the game may only let you spend on weapon-set passive nodes (not confirmed). If so, you will have that many fewer ordinary points.", result.weaponSetPoints)
		end
		if result.pointsUsed < result.budget then
			line(lines, "The rest showed no gain in PoB, so they are left for you to spend.")
		end
		for _, pick in ipairs(result.treePicks) do
			line(lines, "  %s %s", pick.name, pick.effect)
		end
		for _, pick in ipairs(result.ascendancyPicks) do
			line(lines, "  Ascendancy: %s %s", pick.name, pick.effect)
		end
		line(lines, "")
		line(lines, "Gear: %s you can use at level %d:", result.stage.itemRarity == "MAGIC" and "magic (blue) items" or "rare (yellow) items", result.level)
		for _, slot in ipairs(Solver.gear.slots) do
			local plan = result.gear[slot]
			if plan then
				line(lines, "  %s: %s", SLOT_NAMES[slot] or slot, plan.baseName)
				for _, why in ipairs(plan.why) do
					line(lines, "    %s", why)
				end
			end
		end
		if #result.questWhys > 0 then
			line(lines, "")
		end
		for _, why in ipairs(result.questWhys) do
			line(lines, "%s", why)
		end
		line(lines, "")
		line(lines, "What these numbers assume: the quest rewards you have collected by the end of %s, and the resistance penalty the game applies at that point in the campaign.", result.stage.name)
		line(lines, "Nothing else on PoB's Configuration tab (its page for temporary effects) is turned on: no charges, buffs, enemy ailments or special conditions,")
		line(lines, "because nothing in this loadout guarantees them. Real damage can be higher when you have them.")
	end
	return table.concat(lines, "\n")
end

return Explain
