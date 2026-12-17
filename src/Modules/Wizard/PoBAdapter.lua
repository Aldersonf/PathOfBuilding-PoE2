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
		{ "SkillType", SkillType },
		{ "itemLib.getRuneforgedPrefix", itemLib and itemLib.getRuneforgedPrefix },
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

function Adapter.HasLoadout(build, title)
	for _, specTitle in ipairs(build.treeTab:GetSpecList()) do
		if specTitle == title then
			return true
		end
	end
	return false
end

-- Deletes a loadout's four sets and activates nextTitle, as the loadout list's Delete button does (BuildSetService DeleteLoadout).
function Adapter.DeleteLoadout(build, title, nextTitle)
	assert(Adapter.HasLoadout(build, title), "no such loadout: " .. tostring(title))
	assert(Adapter.HasLoadout(build, nextTitle), "no such loadout: " .. tostring(nextTitle))
	build:DeleteLoadout(title, nextTitle)
end

-- Renames a loadout's four sets together (Build.lua RenameLoadout).
function Adapter.RenameLoadout(build, oldTitle, newTitle)
	assert(not newTitle:find("[{}]"), "loadout title must not contain braces: " .. newTitle)
	assert(not Adapter.HasLoadout(build, newTitle), "loadout title already used: " .. newTitle)
	build:RenameLoadout(oldTitle, newTitle)
	build:SyncLoadouts()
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

-- Every obtainable active skill gem: { { weapon, and the Adapter.SkillInfo fields }, ... } sorted by name.
-- Tier 0 entries are skills granted by weapons/items/ascendancies, not gems (PoB's gem tooltip also hides tier 0).
function Adapter.SkillGemList(build)
	local list, seen = { }, { }
	for gemId, gem in pairs(build.data.gems) do
		if gem.tags and gem.tags.grants_active_skill and not gem.tags.support and (gem.Tier or 0) > 0 and not seen[gem.name] then
			seen[gem.name] = true
			local info = Adapter.SkillInfo(build, gemId)
			info.weapon = gem.weaponRequirements
			table.insert(list, info)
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

-- { [slotName] = base type } of the weapons equipped in the active loadout (e.g. "Two Hand Mace"); empty slots are left out.
function Adapter.WeaponTypes(build)
	local types = { }
	for _, slotName in ipairs({ "Weapon 1", "Weapon 2" }) do
		local item = build.itemsTab.items[build.itemsTab.slots[slotName].selItemId]
		if item and item.base then
			types[slotName] = item.base.type
		end
	end
	return types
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

-- ===== Reading results =====

-- The numbers the wizard reads from a calc output; PoB's output field names stay in this file (CalcDefence.lua ~L967-970,
-- CalcPerform.lua ~L1979 for attribute requirements).
function Adapter.Stats(output)
	local function short(attr)
		return math.max(0, (output["Req" .. attr] or 0) - (output[attr] or 0))
	end
	return {
		-- a minion main skill's damage is in output.Minion (BuildDisplayStats minionDisplayStats); it's absent otherwise
		dps = (output.CombinedDPS or 0) + (output.Minion and output.Minion.CombinedDPS or 0),
		ehp = output.TotalEHP or 0,
		life = output.Life or 0,
		energyShield = output.EnergyShield or 0,
		resist = { Fire = output.FireResist or 0, Cold = output.ColdResist or 0, Lightning = output.LightningResist or 0, Chaos = output.ChaosResist or 0 },
		missingRes = { Fire = output.MissingFireResist or 0, Cold = output.MissingColdResist or 0, Lightning = output.MissingLightningResist or 0 },
		-- the cap after penalties: PoB's final value is min(total, max) and its missing value is max - final
		resCap = {
			Fire = (output.FireResist or 0) + (output.MissingFireResist or 0),
			Cold = (output.ColdResist or 0) + (output.MissingColdResist or 0),
			Lightning = (output.LightningResist or 0) + (output.MissingLightningResist or 0),
		},
		attributeShort = { Str = short("Str"), Dex = short("Dex"), Int = short("Int") },
		-- spirit reserved beyond the character's spirit (CalcDefence.lua: Unreserved = max - reserved)
		spiritShort = math.max(0, -(output.SpiritUnreserved or 0)),
	}
end

-- evaluate(change) -> stats of the build with one hypothetical change, without changing the build; base = stats now.
-- change: nil (the build as it is now, e.g. after an in-place gem swap), { nodes = { id, ... } } or { slot = name, item = text }.
function Adapter.Evaluator(build)
	local calcFunc, baseOutput = Adapter.Calculator(build)
	local spec = build.spec
	return function(change)
		local override = { }
		if change and change.nodes then
			override.addNodes = { }
			for _, nodeId in ipairs(change.nodes) do
				override.addNodes[spec.nodes[nodeId]] = true
			end
		elseif change and change.slot then
			override.repSlotName = change.slot
			override.repItem = Adapter.ParseItem(change.item)
		end
		return Adapter.Stats(calcFunc(override))
	end, Adapter.Stats(baseOutput)
end

-- ===== Stage setup =====

-- Character level is build-wide in PoB. Set explicitly while generating; afterwards UseAutoLevel lets PoB derive each
-- loadout's level from its passive points (Build.lua EstimatePlayerProgress), so switching loadouts shows the right level.
-- Mirrors the level box (Build.lua ~L209).
function Adapter.SetCharacterLevel(build, level)
	build.characterLevel = level
	build.characterLevelAutoMode = false
	build.controls.characterLevel:SetText(level)
	build.controls.levelScalingButton.label = "Manual"
	build.configTab:BuildModList()
	build.buildFlag = true
end

function Adapter.UseAutoLevel(build)
	build.characterLevelAutoMode = true
	build.controls.levelScalingButton.label = "Auto"
	build.buildFlag = true
end

-- The area level at which a PoB quest reward counts under the wizard's rules (Stages.questRules), or nil if it is left out.
-- rules.ignoredActs: PoB quest Act numbers to leave out; rules.keep["Area|Info"] = { areaLevel }: quests of those acts kept at that level.
local function questLevel(quest, rules)
	rules = rules or { }
	for _, act in ipairs(rules.ignoredActs or { }) do
		if quest.Act == act then
			local keep = rules.keep and rules.keep[quest.Area .. "|" .. quest.Info]
			return keep and keep.areaLevel or nil
		end
	end
	return quest.AreaLevel
end

-- Passive points at this level once every quest up to areaLevel is done: level - 1 plus quest points, as Build.lua's acts table counts them.
-- Deliberately all of PoB's quests, not Stages.questRules: PoB works out a loadout's level from the points its tree uses
-- (auto level), so any other count makes the loadout show the wrong level (user decision on #47, 2026-12-17).
function Adapter.PassivePointBudget(build, level, areaLevel)
	local points = level - 1
	for _, quest in ipairs(data.questRewards) do
		if quest.questPoints and quest.AreaLevel <= areaLevel then
			points = points + quest.questPoints
		end
	end
	return points
end

-- How many of the passive points PassivePointBudget counts come from "Weapon Set Passive Skill Points" quest rewards.
function Adapter.WeaponSetPointsReached(build, areaLevel)
	local points = 0
	for _, quest in ipairs(data.questRewards) do
		if quest.questPoints and quest.Stat and quest.Stat:find("Weapon Set", 1, true) and quest.AreaLevel <= areaLevel then
			points = points + quest.questPoints
		end
	end
	return points
end

-- Campaign quest rewards as PoB's Config tab lists them (ConfigOptions.lua addQuestModsRewardsConfigOptions):
-- { { var, label, areaLevel, choices = nil (a tick box) or { "None", option, ... } (a dropdown) }, ... }
-- rules: Stages.questRules; quests it leaves out are not listed, so they stay at PoB's default.
function Adapter.QuestRewardOptions(build, rules)
	local list = { }
	for _, quest in ipairs(data.questRewards) do
		local questArea = questLevel(quest, rules)
		if quest.useConfig ~= false and (quest.Stat or quest.Options) and questArea then
			local entry = { var = "quest" .. quest.Description .. quest.Area .. quest.Info, label = quest.Description .. ": " .. quest.Area, areaLevel = questArea }
			if quest.Options then
				entry.choices = { "None" }
				for _, option in ipairs(quest.Options) do
					table.insert(entry.choices, option)
				end
			end
			assert(build.configTab.varControls[entry.var], "PoB has no Config option for quest reward: " .. entry.label)
			table.insert(list, entry)
		end
	end
	return list
end

-- Sets one option on the active config set, as the Config tab's controls do (ConfigTab.lua ~L308).
function Adapter.SetConfig(build, var, value)
	local configTab = build.configTab
	assert(configTab.varControls[var], "unknown Config option: " .. tostring(var))
	configTab.configSets[configTab.activeConfigSetId].input[var] = value
	configTab:UpdateControls()
	configTab:BuildModList()
	build.buildFlag = true
end

-- Current value of an option on the active config set.
function Adapter.GetConfig(build, var)
	local configTab = build.configTab
	return configTab.configSets[configTab.activeConfigSetId].input[var]
end

-- Every option on the active config set whose value differs from PoB's default (ConfigTab defaultState), sorted by var:
-- { { var, value }, ... }. An option with no input counts as default.
function Adapter.ConfigDeviations(build)
	local configTab = build.configTab
	local input = configTab.configSets[configTab.activeConfigSetId].input
	local list = { }
	for var in pairs(configTab.varControls) do
		local value = input[var]
		if value ~= nil and value ~= configTab.defaultState[var] then
			table.insert(list, { var = var, value = value })
		end
	end
	table.sort(list, function(a, b) return a.var < b.var end)
	return list
end

-- Picks the entry of PoB's "Elemental Resistance penalty" option whose label names actName ("Act 1 (0%)", "Endgame (-60%)").
function Adapter.SetResistancePenalty(build, actName)
	for _, entry in ipairs(build.configTab.varControls.resistancePenalty.list) do
		if entry.label:sub(1, #actName + 2) == actName .. " (" then
			Adapter.SetConfig(build, "resistancePenalty", entry.val)
			return entry.val
		end
	end
	error("PoB has no resistance penalty entry for " .. tostring(actName))
end

-- ===== Passive tree =====

-- Snapshot of the active tree for path searches: { [id] = { links = { id, ... }, kind, name, ascendancy, attribute, allocated } }.
-- Leaves out what the wizard never allocates: class starts, decoration, jewel sockets (jewels arrive in Phase 5),
-- multiple-choice nodes, and other ascendancies.
function Adapter.PassiveGraph(build)
	local spec = build.spec
	local graph = { }
	for id, node in pairs(spec.nodes) do
		local wanted = node.type == "Normal" or node.type == "Notable" or node.type == "Keystone"
			or ((node.type == "ClassStart" or node.type == "AscendClassStart") and node.alloc)
		-- a node with an unlock constraint can't be pathed until its unlocking nodes are allocated (PassiveSpec.lua ~L1452)
		for _, unlockId in ipairs(node.unlockConstraint and node.unlockConstraint.nodes or { }) do
			wanted = wanted and spec.nodes[unlockId].alloc
		end
		if wanted and not node.isMultipleChoice and not node.isMultipleChoiceOption
			and (not node.ascendancyName or node.ascendancyName == spec.curAscendClassName) then
			graph[id] = { kind = node.type, name = node.dn, ascendancy = node.ascendancyName, attribute = node.isAttribute or nil, allocated = node.alloc or false, links = { } }
		end
	end
	for id, entry in pairs(graph) do
		for _, other in ipairs(spec.nodes[id].linked) do
			if graph[other.id] then
				table.insert(entry.links, other.id)
			end
		end
		table.sort(entry.links)
	end
	return graph
end

-- Points spent: main tree, ascendancy (PassiveSpec:CountAllocNodes).
function Adapter.PassivePointsUsed(build)
	local used, ascUsed = build.spec:CountAllocNodes()
	return used, ascUsed
end

-- Attribute travel nodes take the player's chosen attribute (PassiveTreeView hotkeys: 1 Str, 2 Dex, 3 Int).
local ATTRIBUTE_INDEX = { Str = 1, Dex = 2, Int = 3 }

function Adapter.SetAttributeChoice(build, attribute)
	build.spec.attributeIndex = assert(ATTRIBUTE_INDEX[attribute], "unknown attribute: " .. tostring(attribute))
end

-- Switches an allocated attribute node, as the tree's attribute hotkeys do (PassiveTreeView.lua ~L449).
function Adapter.SwitchAttributeNode(build, nodeId, attribute)
	local spec = build.spec
	spec:SwitchAttributeNode(nodeId, assert(ATTRIBUTE_INDEX[attribute], "unknown attribute: " .. tostring(attribute)))
	spec:BuildAllDependsAndPaths()
	build.buildFlag = true
end

-- ===== Gems =====

-- { str, dex, int } requirement weights of a gem (Gems.lua reqStr/reqDex/reqInt).
function Adapter.GemAttributes(build, gemId)
	local gem = assert(build.data.gems[gemId], "unknown gem id: " .. tostring(gemId))
	return { Str = gem.reqStr or 0, Dex = gem.reqDex or 0, Int = gem.reqInt or 0 }
end

-- Highest gem level a character of charLevel can use (skill data levelRequirement), up to the gem's natural maximum.
function Adapter.GemLevelFor(build, gemId, charLevel)
	local gem = assert(build.data.gems[gemId], "unknown gem id: " .. tostring(gemId))
	local best = 1
	for level, levelData in pairs(gem.grantedEffect.levels) do
		if level <= (gem.naturalMaxLevel or 1) and (levelData.levelRequirement or 0) <= charLevel and level > best then
			best = level
		end
	end
	return best
end

-- What a skill gem is, for the temp-skill picker: { gemId, name, tier, weaponTypes = { Bow = true, ... } or nil (no weapon
-- needed, e.g. spells), types = { Fire = true, Spell = true, ... } } with type names as in PoB's SkillType (Data/Global.lua).
local function skillInfo(gemId, gem)
	local types = { }
	for name, value in pairs(SkillType) do
		if gem.grantedEffect.skillTypes[value] then
			types[name] = true
		end
	end
	-- A tier T skill is cut from an uncut gem of level >= T, so its gem level starts at T (poe2db, poe2-mechanics-expert on
	-- #20); the character level it needs is that gem level's levelRequirement in PoB's skill data. PoB itself ignores Tier.
	local tierLevel = gem.grantedEffect.levels[gem.Tier or 0]
	local unlockLevel = math.max(1, tierLevel and tierLevel.levelRequirement or 0)
	return { gemId = gemId, name = gem.name, tier = gem.Tier or 0, unlockLevel = unlockLevel, weaponTypes = gem.grantedEffect.weaponTypes, types = types }
end

function Adapter.SkillInfo(build, gemId)
	return skillInfo(gemId, assert(build.data.gems[gemId], "unknown gem id: " .. tostring(gemId)))
end

-- Replaces the group's first gem (its skill), shaped as AddGemToGroup makes gems. Returns the gem entry it replaced.
function Adapter.SetGroupSkill(build, groupIndex, gemId, level)
	local group = assert(build.skillsTab.socketGroupList[groupIndex], "no socket group " .. tostring(groupIndex))
	local gemData = assert(build.data.gems[gemId], "unknown gem id: " .. tostring(gemId))
	local old = group.gemList[1]
	group.gemList[1] = { gemId = gemId, nameSpec = gemData.name, skillId = gemData.grantedEffectId, level = level or 1, quality = 0,
		enabled = true, enableGlobal1 = true, enableGlobal2 = true, count = 1 }
	build.skillsTab:ProcessSocketGroup(group)
	build.buildFlag = true
	return old
end

-- Stats with the group's skill swapped for another skill; the group is restored afterwards.
function Adapter.TrySkill(build, evaluate, groupIndex, gemId, level)
	local group = build.skillsTab.socketGroupList[groupIndex]
	local old = Adapter.SetGroupSkill(build, groupIndex, gemId, level)
	local ok, stats = pcall(evaluate)
	group.gemList[1] = old
	build.skillsTab:ProcessSocketGroup(group)
	assert(ok, stats)
	return stats
end

-- Every obtainable support gem:{ { gemId, name, tier, families = { ... } }, ... } sorted by name. Families are the groups
-- PoB lets only one of apply (CalcSetup.lua addBestSupport).
function Adapter.SupportGemList(build)
	local list, seen = { }, { }
	for gemId, gem in pairs(build.data.gems) do
		if gem.tags and gem.tags.support and (gem.Tier or 0) > 0 and not seen[gem.name] then
			seen[gem.name] = true
			table.insert(list, { gemId = gemId, name = gem.name, tier = gem.Tier, families = gem.grantedEffect and gem.grantedEffect.gemFamily or { } })
		end
	end
	table.sort(list, function(a, b) return a.name < b.name end)
	return list
end

-- Adds a gem to a socket group, shaped as the gem dropdown makes it (GemSelectControl.lua ~L60-80).
function Adapter.AddGemToGroup(build, groupIndex, gemId, level)
	local group = assert(build.skillsTab.socketGroupList[groupIndex], "no socket group " .. tostring(groupIndex))
	local gemData = assert(build.data.gems[gemId], "unknown gem id: " .. tostring(gemId))
	table.insert(group.gemList, {
		gemId = gemId, nameSpec = gemData.name, skillId = gemData.grantedEffectId, level = level or 1, quality = 0,
		enabled = true, enableGlobal1 = true, enableGlobal2 = true, count = 1,
	})
	build.skillsTab:ProcessSocketGroup(group)
	build.buildFlag = true
end

-- Stats with a gem added to a group, then the group restored: the gem dropdown's in-place swap (GemSelectControl.lua ~L84-96).
function Adapter.TryGem(build, evaluate, groupIndex, gemId, level)
	local group = build.skillsTab.socketGroupList[groupIndex]
	Adapter.AddGemToGroup(build, groupIndex, gemId, level)
	local ok, stats = pcall(evaluate)
	table.remove(group.gemList)
	build.skillsTab:ProcessSocketGroup(group)
	assert(ok, stats)
	return stats
end

-- ===== Items =====

local itemCache = setmetatable({ }, { __mode = "v" })

-- PoB item object for item text (cached: the same text always parses the same).
function Adapter.ParseItem(text)
	local item = itemCache[text]
	if not item then
		item = new("Item"):Item(text)
		assert(item.base, "item text did not parse to a known base: " .. tostring(text:match("[^\n]+")))
		itemCache[text] = item
	end
	return item
end

-- baseId: the key of build.data.itemBases. Written with "Base Type Id" because some bases share a name (Item.lua ~L1995).
-- rarity: "MAGIC" or "RARE" (magic items have no separate title line).
local function baseText(build, baseId, prefixIds, suffixIds, roll, rarity)
	local base = assert(build.data.itemBases[baseId], "unknown item base: " .. tostring(baseId))
	local lines = { "Rarity: " .. (rarity or "RARE") }
	if rarity ~= "MAGIC" then
		table.insert(lines, "Build Wizard target")
	end
	for _, line in ipairs({ base.name, "Base Type Id: " .. baseId, "Crafted: true" }) do
		table.insert(lines, line)
	end
	for _, id in ipairs(prefixIds) do
		table.insert(lines, "Prefix: {range:" .. roll .. "}" .. id)
	end
	for _, id in ipairs(suffixIds) do
		table.insert(lines, "Suffix: {range:" .. roll .. "}" .. id)
	end
	local implicits = { }
	for line in (base.implicit or ""):gmatch("[^\n]+") do
		table.insert(implicits, line)
	end
	table.insert(lines, "Implicits: " .. #implicits)
	for _, line in ipairs(implicits) do
		-- implicits roll too: same roll as the affixes, written the way PoB saves it (Item.lua ~L2069)
		if line:match("%(%-?[%d%.]+%-%-?[%d%.]+%)") then
			line = "{range:" .. roll .. "}" .. line
		end
		table.insert(lines, line)
	end
	return table.concat(lines, "\n")
end

-- The name players see for a base.
function Adapter.BaseName(build, baseId)
	return assert(build.data.itemBases[baseId], "unknown item base: " .. tostring(baseId)).name
end

-- A magic or rare item as PoB item text: the base, its implicits and the given affix mod ids, each rolled at `roll`
-- (0 = lowest, 1 = highest) within its range. Same path as the Items tab's crafting (Item.lua Craft). rarity defaults to RARE.
function Adapter.CraftItem(build, baseId, prefixIds, suffixIds, roll, rarity)
	local item = new("Item"):Item(baseText(build, baseId, prefixIds, suffixIds, roll, rarity))
	item:Craft()
	return item:BuildRaw()
end

-- How many prefixes and suffixes an item of this base and rarity can have (Item.lua ~L1807-1820).
function Adapter.AffixLimits(build, baseName, rarity)
	local item = Adapter.ParseItem(baseText(build, baseName, { }, { }, 0, rarity))
	return item.prefixes.limit or item.affixLimit / 2, item.suffixes.limit or item.affixLimit / 2
end

-- Level requirement and attribute requirements of item text (Item.lua requirements, after mods raise them).
function Adapter.ItemRequirements(text)
	local item = Adapter.ParseItem(text)
	return { level = item.requirements.level or 0, Str = item.requirements.str or 0, Dex = item.requirements.dex or 0, Int = item.requirements.int or 0 }
end

-- Rolls of the implicit lines that have a range (0 = lowest, 1 = highest).
function Adapter.ImplicitRolls(text)
	local rolls = { }
	for _, modLine in ipairs(Adapter.ParseItem(text).implicitModLines) do
		if modLine.line:match("%(%-?[%d%.]+%-%-?[%d%.]+%)") then
			table.insert(rolls, modLine.range)
		end
	end
	return rolls
end

-- Mod lines PoB could not parse; empty means every line works in calculations.
function Adapter.UnparsedLines(text)
	local item = Adapter.ParseItem(text)
	local bad = { }
	for _, list in ipairs({ item.implicitModLines, item.explicitModLines }) do
		for _, modLine in ipairs(list) do
			if modLine.extra then
				table.insert(bad, modLine.line)
			end
		end
	end
	return bad
end

-- Item bases that fit slotName and need character level <= charLevel, one per kind: for bases with the same type, tags
-- and implicit, only the highest-level one is kept. Returns base ids (keys of build.data.itemBases), sorted.
-- excludedTags: base tags to skip (e.g. { "runeforged" }).
function Adapter.BaseCandidates(build, slotName, charLevel, excludedTags, onlyType)
	local itemsTab = build.itemsTab
	local best = { }
	for name, base in pairs(build.data.itemBases) do
		local excluded = false
		for _, tag in ipairs(excludedTags or { }) do
			excluded = excluded or base.tags[tag]
			-- most Runeforged weapon and armour bases carry no runeforged tag; PoB knows them by name (ItemTools.lua)
			excluded = excluded or (tag == "runeforged" and itemLib.getRuneforgedPrefix(base.name) ~= nil)
		end
		excluded = excluded or (onlyType ~= nil and base.type ~= onlyType)
		if excluded then goto nextBase end
		-- hidden bases are left out of PoB's own crafting list too (Data.lua itemBaseLists): unique-only and similar
		if not base.hidden and (base.req.level or 0) <= charLevel and not base.variantList and not base.flask and base.type ~= "Jewel" and base.type ~= "Charm" then
			local item = Adapter.ParseItem(baseText(build, name, { }, { }, 0))
			if itemsTab:IsItemValidForSlot(item, slotName) then
				local tags = { }
				for tag in pairs(base.tags) do
					table.insert(tags, tag)
				end
				table.sort(tags)
				local kind = base.type .. "|" .. (base.subType or "") .. "|" .. table.concat(tags, ",") .. "|" .. (base.implicit or ""):gsub("[%d%.%-%(%)]+", "#")
				local current = best[kind]
				local level = base.req.level or 0
				if not current or level > current.level or (level == current.level and name < current.name) then
					best[kind] = { name = name, level = level }
				end
			end
		end
		::nextBase::
	end
	local list = { }
	for _, entry in pairs(best) do
		table.insert(list, entry.name)
	end
	table.sort(list)
	return list
end

-- level requirement of a base with one mod of a given mod level; the same for every build, so kept for the session
local modLevelCache = { }

-- Affixes that roll naturally on this base (spawn weight > 0, Item.lua GetModSpawnWeight) and whose item level
-- requirement fits charLevel (trade rule, CLAUDE.md rule 3), best tier per mod group:
-- { { id, type = "Prefix"|"Suffix", group, tags = { ... }, text }, ... } sorted by id.
function Adapter.AffixOptions(build, baseName, charLevel)
	local item = Adapter.ParseItem(baseText(build, baseName, { }, { }, 0))
	local best = { }
	for id, mod in pairs(item.affixes) do
		if (mod.type == "Prefix" or mod.type == "Suffix") and item:GetModSpawnWeight(mod) > 0 then
			local key = baseName .. "|" .. mod.level -- the requirement a mod adds depends only on its level (Item.lua Craft)
			if not modLevelCache[key] then
				local text = Adapter.CraftItem(build, baseName, mod.type == "Prefix" and { id } or { }, mod.type == "Suffix" and { id } or { }, 0)
				modLevelCache[key] = Adapter.ItemRequirements(text).level
			end
			if modLevelCache[key] <= charLevel then
				local group = mod.group or id
				local current = best[group]
				if not current or mod.level > current.level or (mod.level == current.level and id < current.id) then
					best[group] = { id = id, type = mod.type, group = group, tags = mod.modTags or { }, text = table.concat(mod, " / "), level = mod.level }
				end
			end
		end
	end
	local list = { }
	for _, entry in pairs(best) do
		table.insert(list, entry)
	end
	table.sort(list, function(a, b) return a.id < b.id end)
	return list
end

-- ===== Notes =====

function Adapter.SetNotes(build, text)
	build.notesTab.controls.edit:SetText(text)
	build.notesTab.modFlag = true
end

return Adapter
