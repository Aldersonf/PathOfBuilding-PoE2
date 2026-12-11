-- One full generation of the Phase 1 slice, checked against the hard constraints (build-validation skill).
-- Slow (about a minute and a half): generation is shared by every test in this file.
local Planner = LoadModule("Modules/Wizard/Planner")
local Adapter = LoadModule("Modules/Wizard/PoBAdapter")
local Stages = LoadModule("Data/Wizard/Stages")
local Solver = LoadModule("Data/Wizard/Solver")

local input = { class = "Sorceress", ascendancy = "Stormweaver", skill = "Spark", league = "Standard" }

describe("Wizard generation (Sorceress / Stormweaver / Spark)", function()
	local plan, trees

	setup(function()
		newBuild()
		plan = Planner.Generate(build, input)
		trees = { }
		for index, result in ipairs(plan.stages) do
			Adapter.ActivateLoadout(build, result.title)
			runCallback("OnFrame")
			trees[index] = Adapter.AllocatedNodeIds(build)
		end
	end)

	it("makes one loadout per stage, at the stage's level", function()
		assert.are.equal(#Stages.stages, #plan.stages)
		for index, result in ipairs(plan.stages) do
			assert.is_true(Adapter.HasLoadout(build, result.title))
			Adapter.ActivateLoadout(build, result.title)
			runCallback("OnFrame")
			assert.are.equal(Planner.StageLevel(Stages.stages[index]), build.characterLevel, result.title .. ": PoB's auto level")
		end
	end)

	it("caps resistances where the stage requires it, warns otherwise, and meets attribute requirements everywhere", function()
		local notes = build.notesTab.controls.edit.buf
		for _, result in ipairs(plan.stages) do
			Adapter.ActivateLoadout(build, result.title)
			local _, stats = Adapter.Evaluator(build)
			local section = notes:match("== " .. result.title:gsub("%p", "%%%0") .. " ==(.-)\n== ") or notes:match("== " .. result.title:gsub("%p", "%%%0") .. " ==(.*)")
			for element, missing in pairs(stats.missingRes) do
				if result.stage.resCapRequired then
					assert.are.equal(0, missing, result.title .. ": " .. element .. " resistance")
				elseif missing > 0 then
					assert.truthy(section:find(element:lower() .. "[%a, ]* resistance is below the maximum"), result.title .. ": Notes warn about " .. element)
				end
			end
			for attribute, short in pairs(stats.attributeShort) do
				assert.are.equal(0, short, result.title .. ": " .. attribute)
			end
		end
	end)

	it("uses only legal items: parsed, normal bases, level requirement within the stage", function()
		for _, result in ipairs(plan.stages) do
			for _, slot in ipairs(Solver.gear.slots) do
				local item = result.gear[slot]
				if item then
					assert.are.same({ }, Adapter.UnparsedLines(item.text), result.title .. " " .. slot)
					assert.is_true(Adapter.ItemRequirements(item.text).level <= result.level, result.title .. " " .. slot .. " level requirement")
					assert.is_nil(item.baseName:find("Runeforged", 1, true), result.title .. " " .. slot .. ": " .. item.baseName)
					assert.is_true(#item.Prefix <= item.limit.Prefix and #item.Suffix <= item.limit.Suffix, result.title .. " " .. slot .. " affix count")
					assert.are.equal(result.stage.itemRarity, item.rarity, result.title .. " " .. slot .. " rarity")
					for _, roll in ipairs(Adapter.ImplicitRolls(item.text)) do
						assert.are.equal(Solver.gear.affixRoll, roll, result.title .. " " .. slot .. ": implicits use the same (lowest) roll")
					end
					assert.truthy(item.text:find("Rarity: " .. result.stage.itemRarity, 1, true), result.title .. " " .. slot .. " item text rarity")
					if item.rarity == "MAGIC" then
						assert.are.same({ Prefix = 1, Suffix = 1 }, item.limit, "PoB's magic item affix limits")
					end
				end
			end
		end
	end)

	it("spends no more passive points than the stage has, and earlier trees are subsets of the endgame tree", function()
		for _, result in ipairs(plan.stages) do
			assert.is_true(result.pointsUsed <= result.budget, result.title)
		end
		local endgame = { }
		for _, id in ipairs(trees[#trees]) do
			endgame[id] = true
		end
		for index = 1, #trees - 1 do
			for _, id in ipairs(trees[index]) do
				assert.is_true(endgame[id], plan.stages[index].title .. ": node " .. id .. " is not in the endgame tree")
			end
		end
	end)

	it("sockets no more supports, and no higher support tiers, than the stage allows, and writes the Notes", function()
		for index, result in ipairs(plan.stages) do
			assert.is_true(#result.supportWhys <= Stages.stages[index].supportSockets, result.title)
			for _, support in ipairs(result.supports) do
				assert.is_true(support.tier <= Planner.MaxSupportTier(Stages.stages[index]), result.title .. ": " .. support.name .. " tier " .. support.tier)
			end
		end
		local notes = build.notesTab.controls.edit.buf
		for _, result in ipairs(plan.stages) do
			assert.truthy(notes:find(result.title, 1, true))
		end
	end)

	it("stays within the spirit budget at every stage", function()
		for _, result in ipairs(plan.stages) do
			assert.are.equal(0, result.stats.spiritShort, result.title)
		end
	end)

	it("refuses to generate twice into the same build", function()
		local ok, err = pcall(Planner.Generate, build, input)
		assert.is_false(ok)
		assert.truthy(tostring(err):find("already has the wizard's loadouts", 1, true))
	end)
end)
