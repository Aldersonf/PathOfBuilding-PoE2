-- Pins every PoB behaviour PoBAdapter relies on. If upstream PoB changes one, this fails first with a precise message.
local Adapter = LoadModule("Modules/Wizard/PoBAdapter")

local BODY_ARMOUR = [[
Rarity: Rare
Contract Shell
Leather Vest
+50 to maximum Life
+100 to Armour
]]

-- A normal passive linked to the class start, so it is always reachable.
local function startNeighbourId()
	local start = build.spec.nodes[build.spec.curClass.startNodeId]
	for _, node in ipairs(start.linked) do
		if not node.ascendancyName and node.type == "Normal" then
			return node.id
		end
	end
end

describe("PoBAdapter contract", function()
	before_each(function()
		newBuild()
	end)

	it("self-test passes against this PoB", function()
		local ok, problems = Adapter.SelfTest(build)
		assert.is_true(ok, table.concat(problems, "\n"))
		assert.is_string(Adapter.PoBVersion())
	end)

	it("self-test reports missing internals instead of raising", function()
		local saved = build.NewLoadout
		build.NewLoadout = nil
		local ok, problems = Adapter.SelfTest(build)
		build.NewLoadout = saved
		assert.is_false(ok)
		assert.are.equal("missing PoB internal: build:NewLoadout", problems[1])
	end)

	it("creates a loadout whose four sets PoB links by title", function()
		local loadout = Adapter.NewStageLoadout(build, "01 Act 1")
		assert.are.equal("01 Act 1", build.treeTab.specList[loadout.specId].title)
		assert.are.equal("01 Act 1", build.itemsTab.itemSets[loadout.itemSetId].title)
		assert.are.equal("01 Act 1", build.skillsTab.skillSets[loadout.skillSetId].title)
		assert.are.equal("01 Act 1", build.configTab.configSets[loadout.configSetId].title)
	end)

	it("rejects braces and duplicate titles", function()
		assert.has_error(function() Adapter.NewStageLoadout(build, "Act {1}") end)
		Adapter.NewStageLoadout(build, "02 Endgame")
		assert.has_error(function() Adapter.NewStageLoadout(build, "02 Endgame") end)
	end)

	it("switches between loadouts", function()
		local a = Adapter.NewStageLoadout(build, "A")
		local b = Adapter.NewStageLoadout(build, "B")
		Adapter.ActivateLoadout(build, "A")
		assert.are.equal(a.specId, build.treeTab.activeSpec)
		assert.are.equal(a.itemSetId, build.itemsTab.activeItemSetId)
		Adapter.ActivateLoadout(build, "B")
		assert.are.equal(b.skillSetId, build.skillsTab.activeSkillSetId)
		assert.are.equal(b.configSetId, build.configTab.activeConfigSetId)
	end)

	it("sets class and ascendancy", function()
		Adapter.SetClass(build, "Sorceress", "Stormweaver")
		assert.are.equal("Sorceress", build.spec.curClassName)
		assert.are.equal("Stormweaver", build.spec.curAscendClassName)
		assert.has_error(function() Adapter.SetClass(build, "Not A Class") end)
	end)

	it("allocates reachable nodes and rejects unknown ones", function()
		Adapter.SetClass(build, "Sorceress")
		local nodeId = startNeighbourId()
		assert.is_number(nodeId)
		Adapter.AllocateNodes(build, { nodeId })
		assert.is_true(build.spec.allocNodes[nodeId] ~= nil)
		assert.truthy(table.concat(Adapter.AllocatedNodeIds(build), ","):find(tostring(nodeId), 1, true))
		assert.has_error(function() Adapter.AllocateNodes(build, { -1 }) end)
	end)

	it("adds a main skill group that PoB calculates", function()
		local gemId = Adapter.FindGem(build, "Fireball")
		assert.is_string(gemId)
		Adapter.AddSkillGroup(build, { { gemId = gemId, level = 20 } }, { main = true })
		local _, base = Adapter.Calculator(build)
		assert.is_true((base.CombinedDPS or 0) > 0)
		assert.has_error(function() Adapter.AddSkillGroup(build, { { gemId = "no such gem" } }) end)
	end)

	it("equips an item and a what-if removes it without changing the build", function()
		Adapter.EquipItem(build, "Body Armour", BODY_ARMOUR)
		local calcFunc, base = Adapter.Calculator(build)
		local without = calcFunc({ repSlotName = "Body Armour", repItem = nil })
		assert.is_true(base.Life > without.Life)
		local _, again = Adapter.Calculator(build)
		assert.are.equal(base.Life, again.Life)
		assert.has_error(function() Adapter.EquipItem(build, "No Such Slot", BODY_ARMOUR) end)
		assert.has_error(function() Adapter.EquipItem(build, "Body Armour", "Rarity: Rare\nJunk\nNot A Base") end)
	end)

	it("scores an added node with addNodes", function()
		Adapter.SetClass(build, "Sorceress")
		local node = build.spec.nodes[startNeighbourId()]
		local calcFunc = Adapter.Calculator(build)
		local out = calcFunc({ addNodes = { [node] = true } })
		assert.is_table(out)
		assert.is_nil(build.spec.allocNodes[node.id])
	end)

	it("lists classes with their ascendancies", function()
		local sorceress
		for _, class in ipairs(Adapter.ClassList(build)) do
			if class.name == "Sorceress" then sorceress = class end
		end
		assert.is_table(sorceress)
		assert.truthy(table.concat(sorceress.ascendancies, ","):find("Stormweaver", 1, true))
		assert.is_nil(table.concat(sorceress.ascendancies, ","):find("None", 1, true))
	end)

	it("lists obtainable active skill gems only, each once", function()
		local seen = { }
		for _, skill in ipairs(Adapter.SkillGemList(build)) do
			assert.is_nil(seen[skill.name], "listed twice: " .. skill.name)
			seen[skill.name] = true
			assert.is_true(skill.tier > 0)
			assert.is_nil(build.data.gems[skill.gemId].tags.support)
		end
		assert.is_true(seen["Spark"])
		assert.is_nil(seen["Mace Strike"]) -- tier 0: granted by maces, not a gem
	end)

	it("FindGem prefers the real gem over a tier-0 granted variant", function()
		assert.is_true(build.data.gems[Adapter.FindGem(build, "Spark")].Tier > 0)
	end)

	it("saves loadout titles in PoB's XML", function()
		Adapter.NewStageLoadout(build, "01 Act 1")
		local xml = Adapter.SaveXML(build)
		assert.truthy(xml:find('title="01 Act 1"', 1, true))
	end)
end)
