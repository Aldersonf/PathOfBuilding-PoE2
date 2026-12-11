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

	it("Supported.lua names a real default pick and real PoB skill types", function()
		local default = Supported.default
		local found = false
		for _, class in ipairs(Adapter.ClassList(build)) do
			for _, name in ipairs(class.ascendancies) do
				found = found or (class.name == default.class and name == default.ascendancy)
			end
		end
		assert.is_true(found, "unknown class/ascendancy " .. default.class .. " / " .. default.ascendancy)
		assert.is_string(Adapter.FindGem(build, default.skill), "unknown skill gem " .. default.skill)
		for _, name in ipairs(Supported.mainSkillTypes) do assert.is_number(SkillType[name], name) end
		for _, name in ipairs(Supported.comingSoonTypes) do assert.is_number(SkillType[name], name) end
		for _, name in ipairs(Supported.notMainSkillTypes) do assert.is_number(SkillType[name], name) end
	end)

	it("starts on the default pick and labels only skills that can't carry a build coming soon", function()
		local tab = build.buildWizardTab
		assert.are.same({ class = "Sorceress", ascendancy = "Stormweaver", skill = "Spark" }, tab.input)
		assert.is_true(tab:IsSelectionSupported())
		assert.are.equal("Spark", tab.controls.skillDrop:GetSelValue().name)
		assert.is_nil(labelOf(tab.controls.skillDrop, "Spark"):find("coming soon", 1, true))
		assert.is_nil(labelOf(tab.controls.skillDrop, "Fireball"):find("coming soon", 1, true))
		assert.is_nil(labelOf(tab.controls.skillDrop, "Raise Zombie"):find("(", 1, true), "minion skills are supported since #48")
		assert.truthy(labelOf(tab.controls.skillDrop, "Herald of Ice"):find("not a main skill", 1, true), "a buff can't be a main skill")
		assert.truthy(labelOf(tab.controls.skillDrop, "Lightning Arrow"):find("Bow", 1, true))
		assert.truthy(labelOf(tab.controls.skillDrop, "Spark"):find("no weapon requirement", 1, true))
		assert.is_nil(labelOf(tab.controls.classDrop, "Warrior"):find("coming soon", 1, true))
		assert.is_true(tab.controls.generate:IsEnabled())
		tab.input.skill = "Herald of Ice"
		assert.is_false(tab.controls.generate:IsEnabled(), "Generate stays off for a skill that can't be a main skill")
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
		assert.is_true(tab:IsSelectionSupported(), "every class is supported")
		selectByName(tab.controls.ascendDrop, "Pick for me")
		assert.are.equal("Pick for me", tab.input.ascendancy)
		assert.is_true(tab:IsSelectionSupported())
		selectByName(tab.controls.skillDrop, "Herald of Ice")
		assert.is_false(tab:IsSelectionSupported())
		assert.truthy(tab:StatusText():find("can't build around this skill yet", 1, true))
		assert.is_true(tab.modFlag)
	end)

	it("saves and reloads its inputs, keeping wizard XML it doesn't know", function()
		local tab = build.buildWizardTab
		selectByName(tab.controls.classDrop, "Ranger")
		selectByName(tab.controls.ascendDrop, "Deadeye")
		selectByName(tab.controls.skillDrop, "Lightning Arrow")
		tab.leagues = { "Standard", "Hardcore" }
		tab:RefreshLeagues()
		tab.controls.leagueDrop:SetSel(2)
		local xml = build:SaveDB("wizard tab")
		xml = xml:gsub("(<BuildWizard [^>]-)/>", "%1><FutureSection keep=\"yes\"/></BuildWizard>")
		assert.truthy(xml:find("FutureSection", 1, true))

		loadBuildFromXML(xml, "wizard tab")
		local loaded = build.buildWizardTab
		assert.are.same({ class = "Ranger", ascendancy = "Deadeye", skill = "Lightning Arrow", league = "Hardcore" }, loaded.input)
		assert.are.equal("Deadeye", loaded.controls.ascendDrop:GetSelValue().name)
		assert.truthy(build:SaveDB("again"):find('<FutureSection keep="yes"/>', 1, true))
	end)

	describe("trade league list", function()
		local realDownload
		before_each(function() realDownload = launch.DownloadPage end)
		after_each(function() launch.DownloadPage = realDownload end)

		-- Fakes the trade site's reply; PoB's own TradeQueryRequests:FetchLeagues parses it.
		local function tradeSiteReplies(body, errMsg)
			launch.DownloadPage = function(_, url, callback)
				assert.truthy(url:find("api/trade2/data/leagues", 1, true))
				callback(body and { body = body }, errMsg)
			end
		end

		it("lists PoE2 leagues newest first, permanent leagues last, and defaults to the newest", function()
			tradeSiteReplies([[{"result":[{"id":"Standard","realm":"poe2"},{"id":"Test League","realm":"poe2"},
				{"id":"Hardcore","realm":"poe2"},{"id":"HC Test League","realm":"poe2"},{"id":"PoE1 League","realm":"pc"}]}]])
			local tab = build.buildWizardTab
			tab:StartLeagueFetch()
			assert.are.same({ "Test League", "HC Test League", "Standard", "Hardcore" }, tab.controls.leagueDrop.list)
			assert.are.equal("Test League", tab.input.league)
			assert.are.equal("Test League", tab.controls.leagueDrop:GetSelValue())
			assert.is_nil(tab.leagueNote)
		end)

		it("falls back to the permanent leagues when the trade site can't be reached", function()
			tradeSiteReplies(nil, "timeout")
			local tab = build.buildWizardTab
			tab:StartLeagueFetch()
			assert.are.same({ "Standard", "Hardcore" }, tab.controls.leagueDrop.list)
			assert.are.equal("Standard", tab.input.league)
			assert.truthy(tab.leagueNote:find("Couldn't reach", 1, true))
		end)

		it("keeps a saved league that is no longer listed, and fetches only once", function()
			local calls = 0
			launch.DownloadPage = function(_, _, callback)
				calls = calls + 1
				callback({ body = [[{"result":[{"id":"Standard","realm":"poe2"},{"id":"Hardcore","realm":"poe2"}]}]] })
			end
			local tab = build.buildWizardTab
			tab.input.league = "Old League"
			tab:StartLeagueFetch()
			tab:StartLeagueFetch()
			assert.are.equal(1, calls)
			assert.are.same({ "Old League", "Standard", "Hardcore" }, tab.controls.leagueDrop.list)
			assert.are.equal("Old League", tab.input.league)
		end)
	end)

	it("shows the update message and no pickers when the self-test fails", function()
		local tab = new("BuildWizardTab"):BuildWizardTab({ })
		assert.is_false(tab.selfTestOk)
		assert.is_nil(tab.controls.classDrop)
		assert.truthy(tab:StatusText():find("needs an update", 1, true))
	end)
end)
