-- Wizard tab (#9): pickers, supported-pair labelling, persistence, graceful failure.
local Adapter = LoadModule("Modules/Wizard/PoBAdapter")
local Supported = LoadModule("Data/Wizard/Supported")

local function selectByName(drop, name)
	for index, item in ipairs(drop.list) do
		if item.name == name then
			drop:SetSel(index)
			return
		end
	end
	error("not in list: " .. name)
end

local function labelOf(drop, name)
	for _, item in ipairs(drop.list) do
		if item.name == name then
			return item.label
		end
	end
end

describe("Build Wizard tab", function()
	before_each(function()
		newBuild()
	end)

	it("is constructed, passes its self-test and has a sidebar button", function()
		local tab = build.buildWizardTab
		assert.is_table(tab)
		assert.is_true(tab.selfTestOk, table.concat(tab.selfTestProblems or { }, "\n"))
		assert.is_true(build.controls.modeWizard:IsShown())
		assert.are.equal(tab, build.savers.BuildWizard)
	end)

	it("every supported pair names a real class, ascendancy and skill gem", function()
		local classes = { }
		for _, class in ipairs(Adapter.ClassList(build)) do
			classes[class.name] = { }
			for _, name in ipairs(class.ascendancies) do
				classes[class.name][name] = true
			end
		end
		local skills = { }
		for _, skill in ipairs(Adapter.SkillGemList(build)) do
			skills[skill.name] = true
		end
		for _, pair in ipairs(Supported.pairs) do
			assert.is_table(classes[pair.class], "unknown class " .. pair.class)
			assert.is_true(classes[pair.class][pair.ascendancy] == true, "unknown ascendancy " .. pair.ascendancy)
			assert.is_true(skills[pair.skill] == true, "unknown skill gem " .. pair.skill)
		end
	end)

	it("defaults to the supported slice and labels everything else coming soon", function()
		local tab = build.buildWizardTab
		assert.are.same({ class = "Sorceress", ascendancy = "Stormweaver", skill = "Spark", league = "Standard" }, tab.input)
		assert.is_true(tab:IsSelectionSupported())
		assert.are.equal("Spark", tab.controls.skillDrop:GetSelValue().name)
		assert.is_nil(labelOf(tab.controls.skillDrop, "Spark"):find("coming soon", 1, true))
		assert.truthy(labelOf(tab.controls.skillDrop, "Fireball"):find("coming soon", 1, true))
		assert.truthy(labelOf(tab.controls.skillDrop, "Lightning Arrow"):find("Bow", 1, true))
		assert.truthy(labelOf(tab.controls.skillDrop, "Spark"):find("no weapon requirement", 1, true))
		assert.truthy(labelOf(tab.controls.classDrop, "Warrior"):find("coming soon", 1, true))
		assert.is_false(tab.controls.generate:IsEnabled())
	end)

	it("lists every skill gem PoB has, once each", function()
		local tab = build.buildWizardTab
		assert.are.equal(#Adapter.SkillGemList(build), #tab.controls.skillDrop.list)
	end)

	it("changing class resets the ascendancy and explains unsupported picks", function()
		local tab = build.buildWizardTab
		selectByName(tab.controls.classDrop, "Warrior")
		assert.are.equal("Warrior", tab.input.class)
		assert.are_not.equal("Stormweaver", tab.input.ascendancy)
		assert.is_false(tab:IsSelectionSupported())
		assert.truthy(tab:StatusText():find("coming soon", 1, true))
		assert.is_true(tab.modFlag)
	end)

	it("saves and reloads its inputs, keeping wizard XML it doesn't know", function()
		local tab = build.buildWizardTab
		selectByName(tab.controls.classDrop, "Ranger")
		selectByName(tab.controls.ascendDrop, "Deadeye")
		selectByName(tab.controls.skillDrop, "Lightning Arrow")
		tab.controls.leagueEdit:SetText("Hardcore", true)
		local xml = build:SaveDB("wizard tab")
		xml = xml:gsub("(<BuildWizard [^>]-)/>", "%1><FutureSection keep=\"yes\"/></BuildWizard>")
		assert.truthy(xml:find("FutureSection", 1, true))

		loadBuildFromXML(xml, "wizard tab")
		local loaded = build.buildWizardTab
		assert.are.same({ class = "Ranger", ascendancy = "Deadeye", skill = "Lightning Arrow", league = "Hardcore" }, loaded.input)
		assert.are.equal("Deadeye", loaded.controls.ascendDrop:GetSelValue().name)
		assert.truthy(build:SaveDB("again"):find('<FutureSection keep="yes"/>', 1, true))
	end)

	it("shows the update message and no pickers when the self-test fails", function()
		local tab = new("BuildWizardTab"):BuildWizardTab({ })
		assert.is_false(tab.selfTestOk)
		assert.is_nil(tab.controls.classDrop)
		assert.truthy(tab:StatusText():find("needs an update", 1, true))
	end)
end)
