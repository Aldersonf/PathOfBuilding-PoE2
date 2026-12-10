-- Phase 0 spike (#3): two loadouts built through the adapter survive save -> reload intact.
-- Also writes the saved build to spec/Wizard/out/spike.xml so it can be opened in PoB by hand.
local Adapter = LoadModule("Modules/Wizard/PoBAdapter")

local ACT1_ARMOUR = "Rarity: Rare\nSpike Act One Vest\nLeather Vest\n+20 to maximum Life\n"
local ENDGAME_ARMOUR = "Rarity: Rare\nSpike Endgame Plate\nLeather Vest\n+90 to maximum Life\n+30% to Fire Resistance\n"

-- First `count` normal passives in breadth-first order from the class start: always reachable, deterministic.
local function nearbyNodeIds(count)
	local start = build.spec.nodes[build.spec.curClass.startNodeId]
	local ids, seen, queue = { }, { [start.id] = true }, { start }
	while #queue > 0 and #ids < count do
		local node = table.remove(queue, 1)
		local linked = { }
		for _, other in ipairs(node.linked) do
			table.insert(linked, other)
		end
		table.sort(linked, function(a, b) return a.id < b.id end)
		for _, other in ipairs(linked) do
			if not seen[other.id] and not other.ascendancyName and other.type == "Normal" then
				seen[other.id] = true
				table.insert(ids, other.id)
				table.insert(queue, other)
				if #ids == count then break end
			end
		end
	end
	return ids
end

local function makeStage(title, ascendancy, nodeCount, gemLevel, armourText)
	Adapter.NewStageLoadout(build, title)
	Adapter.ActivateLoadout(build, title)
	Adapter.SetClass(build, "Sorceress", ascendancy)
	Adapter.AllocateNodes(build, nearbyNodeIds(nodeCount))
	Adapter.AddSkillGroup(build, { { gemId = Adapter.FindGem(build, "Fireball"), level = gemLevel } }, { main = true })
	Adapter.EquipItem(build, "Body Armour", armourText)
	return Adapter.AllocatedNodeIds(build)
end

local function snapshot(title)
	Adapter.ActivateLoadout(build, title)
	-- the UI runs a frame after every switch; that frame re-estimates the build-wide character level from this tree's points
	runCallback("OnFrame")
	local armourId = build.itemsTab.activeItemSet["Body Armour"].selItemId
	local group = build.skillsTab.socketGroupList[1]
	return {
		class = build.spec.curClassName,
		ascendancy = build.spec.curAscendClassName,
		nodes = table.concat(Adapter.AllocatedNodeIds(build), ","),
		gemName = group and group.gemList[1].nameSpec,
		gemLevel = group and group.gemList[1].level,
		groups = #build.skillsTab.socketGroupList,
		armour = armourId and build.itemsTab.items[armourId] and build.itemsTab.items[armourId].name,
		level = build.characterLevel,
		life = select(2, Adapter.Calculator(build)).Life,
	}
end

describe("Phase 0 spike", function()
	it("two loadouts survive save and reload intact", function()
		newBuild()
		local act1Nodes = makeStage("01 Act 1", nil, 2, 1, ACT1_ARMOUR)
		local endNodes = makeStage("02 Endgame", "Stormweaver", 6, 20, ENDGAME_ARMOUR)
		assert.is_true(#endNodes > #act1Nodes)

		local before = { act1 = snapshot("01 Act 1"), endgame = snapshot("02 Endgame") }
		-- the two stages really differ, so a mix-up on reload would be caught
		assert.are_not.equal(before.act1.nodes, before.endgame.nodes)
		assert.are_not.equal(before.act1.armour, before.endgame.armour)
		assert.are_not.equal(before.act1.gemLevel, before.endgame.gemLevel)
		assert.are_not.equal(before.act1.ascendancy, before.endgame.ascendancy)
		assert.is_true(before.endgame.life > before.act1.life)
		-- character level is build-wide, but auto mode re-estimates it per active tree on switch
		assert.is_true(before.endgame.level > before.act1.level)

		local xml = Adapter.SaveXML(build, "Wizard spike")
		require("lfs").mkdir("../spec/Wizard/out")
		local file = assert(io.open("../spec/Wizard/out/spike.xml", "w"))
		file:write(xml)
		file:close()

		loadBuildFromXML(xml, "Wizard spike")
		local after = { act1 = snapshot("01 Act 1"), endgame = snapshot("02 Endgame") }
		assert.are.same(before, after)
	end)
end)
