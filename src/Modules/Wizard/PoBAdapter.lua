-- Build Wizard: PoBAdapter
-- THE ONLY wizard file allowed to touch PoB internals (see .claude/skills/upstream-compatibility).
-- Every other wizard module calls this small API. When PoB changes, only this file changes.
-- Each call mirrors a code path PoB itself uses; the reference is in the comment above it.
-- Errors are raised with error(); the tab wraps entry points in pcall.

local Adapter = {}

function Adapter.PoBVersion()
	return launch and launch.versionNumber or "?"
end

-- Every PoB internal the adapter relies on. SelfTest checks each one exists before the tab enables Generate.
local function contract(build)
	return {
		{ "launch.versionNumber", launch and launch.versionNumber },
		{ "new", new },
		{ "build:NewLoadout", build.NewLoadout },
		{ "build:GetLoadoutByName", build.GetLoadoutByName },
		{ "build:SetActiveLoadout", build.SetActiveLoadout },
		{ "build:SaveDB", build.SaveDB },
		{ "build.data.gems", build.data and build.data.gems },
		{ "treeTab:GetSpecList", build.treeTab and build.treeTab.GetSpecList },
		{ "spec:SelectClass", build.spec and build.spec.SelectClass },
		{ "spec:SelectAscendClass", build.spec and build.spec.SelectAscendClass },
		{ "spec:AllocNode", build.spec and build.spec.AllocNode },
		{ "spec.tree.classNameMap", build.spec and build.spec.tree and build.spec.tree.classNameMap },
		{ "skillsTab:ProcessSocketGroup", build.skillsTab and build.skillsTab.ProcessSocketGroup },
		{ "skillsTab.socketGroupList", build.skillsTab and build.skillsTab.socketGroupList },
		{ "itemsTab:AddItem", build.itemsTab and build.itemsTab.AddItem },
		{ "itemsTab:PopulateSlots", build.itemsTab and build.itemsTab.PopulateSlots },
		{ "itemsTab.slots", build.itemsTab and build.itemsTab.slots },
		{ "calcs.getMiscCalculator", build.calcsTab and build.calcsTab.calcs and build.calcsTab.calcs.getMiscCalculator },
	}
end

-- Returns ok, problems (list of plain strings). Never raises.
function Adapter.SelfTest(build)
	local problems = { }
	local ok, err = pcall(function()
		for _, entry in ipairs(contract(build)) do
			if entry[2] == nil then
				table.insert(problems, "missing PoB internal: " .. entry[1])
			end
		end
	end)
	if not ok then
		table.insert(problems, "self-test crashed: " .. tostring(err))
	end
	return #problems == 0, problems
end

-- Loadouts. PoB links a loadout's four sets by identical title; `{...}` switches to link-id mode (Build.lua SyncLoadouts).
-- Mirrors the "New loadout" action: buildMode:NewLoadout.
function Adapter.NewStageLoadout(build, title)
	assert(type(title) == "string" and title ~= "", "loadout title must be a non-empty string")
	assert(not title:find("[{}]"), "loadout title must not contain braces: " .. title)
	for _, specTitle in ipairs(build.treeTab:GetSpecList()) do
		assert(specTitle ~= title, "loadout title already used: " .. title)
	end
	build:NewLoadout(title)
	local loadout = build:GetLoadoutByName(title)
	assert(loadout and loadout.specId and loadout.itemSetId and loadout.skillSetId and loadout.configSetId,
		"PoB did not link all four sets for loadout: " .. title)
	return loadout
end

function Adapter.ActivateLoadout(build, title)
	local loadout = build:GetLoadoutByName(title)
	assert(loadout and loadout.specId, "no such loadout: " .. tostring(title))
	build:SetActiveLoadout(loadout)
end

-- Class/ascendancy on the active tree. Call on a fresh tree: PoB's SelectClass keeps other allocated nodes.
function Adapter.SetClass(build, className, ascendancyName)
	local spec = build.spec
	local classId = spec.tree.classNameMap[className]
	assert(classId, "unknown class: " .. tostring(className))
	spec:SelectClass(classId)
	if ascendancyName then
		local found
		for ascendClassId, ascendClass in pairs(spec.curClass.classes) do
			if ascendClass.name == ascendancyName then
				found = ascendClassId
			end
		end
		assert(found, "unknown ascendancy for " .. className .. ": " .. tostring(ascendancyName))
		spec:SelectAscendClass(found)
	end
	build.buildFlag = true
end

-- Allocates each node with its shortest path, as clicking it in the tree does. Raises if a node can't be reached.
function Adapter.AllocateNodes(build, nodeIds)
	local spec = build.spec
	for _, nodeId in ipairs(nodeIds) do
		local node = spec.nodes[nodeId]
		assert(node, "unknown passive node id: " .. tostring(nodeId))
		spec:AllocNode(node)
		assert(node.alloc, "passive node could not be allocated (no path): " .. tostring(nodeId))
	end
	build.buildFlag = true
end

function Adapter.AllocatedNodeIds(build)
	local ids = { }
	for nodeId in pairs(build.spec.allocNodes) do
		table.insert(ids, nodeId)
	end
	table.sort(ids)
	return ids
end

-- Gem id by exact gem name, or nil.
function Adapter.FindGem(build, name)
	for gemId, gem in pairs(build.data.gems) do
		if gem.name == name then
			return gemId
		end
	end
end

-- gems: { { gemId = ..., level = n, quality = n }, ... }. Same group shape ImportTab builds (ImportTab.lua ~L1173/1249).
-- PasteSocketGroup is not used: it reads the user's clipboard first.
function Adapter.AddSkillGroup(build, gems, opts)
	opts = opts or { }
	local group = { label = opts.label or "", enabled = true, gemList = { } }
	for _, gem in ipairs(gems) do
		local gemData = build.data.gems[gem.gemId]
		assert(gemData, "unknown gem id: " .. tostring(gem.gemId))
		table.insert(group.gemList, {
			gemId = gem.gemId, nameSpec = gemData.name, level = gem.level or 1, quality = gem.quality or 0,
			enabled = true, enableGlobal1 = true, enableGlobal2 = true, count = 1,
		})
	end
	local list = build.skillsTab.socketGroupList
	table.insert(list, group)
	build.skillsTab:ProcessSocketGroup(group)
	if opts.main then
		build.mainSocketGroup = #list
	end
	build.buildFlag = true
	return #list
end

-- Parses item text (PoB item format) and equips it in slotName, as ImportTab does (ImportTab.lua ~L1584).
function Adapter.EquipItem(build, slotName, itemText)
	local itemsTab = build.itemsTab
	assert(itemsTab.slots[slotName], "unknown item slot: " .. tostring(slotName))
	local item = new("Item"):Item(itemText)
	assert(item.base, "item text did not parse to a known base: " .. tostring(itemText:match("[^\n]+")))
	itemsTab:AddItem(item, true)
	itemsTab.slots[slotName]:SetSelItemId(item.id)
	itemsTab:PopulateSlots()
	build.buildFlag = true
	return item.id
end

-- Fresh what-if calculator: calcFunc(override) returns output without changing the build; baseOutput is the current build.
-- Always fresh, because calcsTab:GetMiscCalculator() is only refreshed by a UI frame. Override keys: see pob2-codebase skill.
function Adapter.Calculator(build)
	return build.calcsTab.calcs.getMiscCalculator(build)
end

-- The build as PoB's own save XML text.
function Adapter.SaveXML(build, name)
	return build:SaveDB(name or "Build Wizard")
end

return Adapter
