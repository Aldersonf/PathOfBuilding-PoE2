-- Stage data must agree with PoB's own data. A PoB data update (e.g. PoE2 1.0) that moves these fails here first.
local Stages = LoadModule("Data/Wizard/Stages")

describe("Wizard stage data", function()
	before_each(function()
		newBuild()
	end)

	it("every penaltyAct names an entry of PoB's resistancePenalty option", function()
		local labels = { }
		for _, entry in ipairs(build.configTab.varControls.resistancePenalty.list) do
			table.insert(labels, entry.label)
		end
		for _, stage in ipairs(Stages.stages) do
			local found = false
			for _, label in ipairs(labels) do
				if label:sub(1, #stage.penaltyAct + 2) == stage.penaltyAct .. " (" then found = true end
			end
			assert.is_true(found, stage.id .. ": no resistancePenalty entry for " .. stage.penaltyAct .. " in " .. table.concat(labels, ", "))
		end
	end)

	it("campaign stage area levels match the highest quest area level of that act in PoB's data", function()
		for _, stage in ipairs(Stages.stages) do
			local act = stage.name:match("^Act (%d+)$")
			if act then
				local highest = 0
				for _, quest in ipairs(data.questRewards) do
					if quest.Act == tonumber(act) then
						highest = math.max(highest, quest.AreaLevel)
					end
				end
				assert.are.equal(highest, stage.areaLevel, stage.id)
			end
		end
	end)

	it("every stage has an id, a level source and support sockets", function()
		for _, stage in ipairs(Stages.stages) do
			assert.is_string(stage.id)
			assert.is_true(stage.charLevel ~= nil or stage.areaLevel ~= nil, stage.id)
			assert.is_number(stage.supportSockets)
			assert.truthy(stage.itemRarity == "MAGIC" or stage.itemRarity == "RARE", stage.id .. " itemRarity")
			assert.is_boolean(stage.resCapRequired, stage.id)
		end
		assert.is_number(Stages.overLevel)
		local previous
		for _, step in ipairs(Stages.supportTiers) do
			assert.is_true(not previous or (step.areaLevel > previous.areaLevel and step.tier > previous.tier), "supportTiers rise with area level")
			previous = step
		end
		assert.is_true(Stages.stages[#Stages.stages].resCapRequired, "endgame must require capped resistances (CLAUDE.md rule 4)")
	end)
end)
