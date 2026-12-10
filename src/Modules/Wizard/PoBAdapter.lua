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
		{ "spec.tree.classes", build.spec and build.spec.tree and build.spec.tree.classes },
		{ "skillsTab:ProcessSocketGroup", build.skillsTab and build.skillsTab.ProcessSocketGroup },
		{ "skillsTab.socketGroupList", build.skillsTab and build.skillsTab.socketGroupList },
		{ "itemsTab:AddItem", build.itemsTab and build.itemsTab.AddItem },
		{ "itemsTab:PopulateSlots", build.itemsTab and build.itemsTab.PopulateSlots },
		{ "itemsTab.slots", build.itemsTab and build.itemsTab.slots },
		{ "calcs.getMiscCalculator", build.calcsTab and build.calcsTab.calcs and build.calcsTab.calcs.getMiscCalculator },	}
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

-- Classes with their ascendancy names, from the active tree: { { name = "Sorceress", ascendancies = { "Chronomancer", ... } }, ... }
function Adapter.ClassList(build)
	local list = { }
	for _, class in pairs(build.spec.tree.classes) do
		local ascendancies = { }
		for ascendClassId, ascendClass in pairs(class.classes) do
			if ascendClassId ~= 0 then -- 0 is PoB's "None"
				table.insert(ascendancies, ascendClass.name)
			end
		end
		table.sort(ascendancies)
		table.insert(list, { name = class.name, ascendancies = ascendancies })
	end
	table.sort(list, function(a, b) return a.name < b.name end)
	return list
end

-- Every obtainable active skill gem: { { gemId, name, tier, weapon }, ... } sorted by name.
-- Tier 0 entries are skills granted by weapons/items/ascendancies, not gems (PoB's gem tooltip also hides tier 0).
function Adapter.SkillGemList(build)
	local list, seen = { }, { }
	for gemId, gem in pairs(build.data.gems) do
		if gem.tags and gem.tags.grants_active_skill and not gem.tags.support and (gem.Tier or 0) > 0 and not seen[gem.name] then
			seen[gem.name] = true
			table.insert(list, { gemId = gemId, name = gem.name, tier = gem.Tier, weapon = gem.weaponRequirements })
		end
	end
	table.sort(list, function(a, b) return a.name < b.name end)
	return list
end

-- PoE2 trade leagues from the trade site, async: callback(leagues, errMsg). Same request and ordering as PoB's trade
-- search (TradeQuery.lua ~L64, ~L476-490): newest leagues first, then Standard and Hardcore. On failure PoB's
-- TradeQueryRequests:FetchLeagues already passes its fallback { "Standard", "Hardcore" } with errMsg.
function Adapter.FetchTradeLeagues(callback)
	if not main.api then -- FetchLeagues reads main.api.authToken; TradeQuery creates it the same way
		main.api = new("PoEAPI"):PoEAPI(main.lastToken, main.lastRefreshToken, main.tokenExpiry)
	end
	new("TradeQueryRequests"):TradeQueryRequests():FetchLeagues("poe2", function(leagues, errMsg)
		local sorted = { }
		for _, league in ipairs(leagues or { }) do
			if league ~= "Standard" and league ~= "Hardcore" then
				table.insert(sorted, league)
			end
		end
		table.insert(sorted, "Standard")
		table.insert(sorted, "Hardcore")
		callback(sorted, errMsg)
	end)
end

-- Gem id by exact gem name, or nil. Some names exist twice (a real gem plus a tier-0 granted variant):
-- prefer the highest tier, then the lowest id, so the answer never depends on table order.
function Adapter.FindGem(build, name)
	local bestId, bestTier
	for gemId, gem in pairs(build.data.gems) do
		local tier = gem.Tier or 0
		if gem.name == name and (not bestId or tier > bestTier or (tier == bestTier and gemId < bestId)) then
			bestId, bestTier = gemId, tier
		end
	end
	return bestId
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
