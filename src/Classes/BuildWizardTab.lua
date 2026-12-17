-- Build Wizard tab: the player picks class, ascendancy, main skill and trade league, then presses Generate.
-- PoB data comes only through PoBAdapter; Generate runs Modules/Wizard/Planner.
local Adapter = LoadModule("Modules/Wizard/PoBAdapter")
local Supported = LoadModule("Data/Wizard/Supported")
local Planner = LoadModule("Modules/Wizard/Planner")
local GemPlanner = LoadModule("Modules/Wizard/GemPlanner")
local t_insert = table.insert

local COMING_SOON = " ^8(coming soon)"

local NOT_MAIN = " ^8(utility skill, not a main skill)"

-- skill: an entry of Adapter.SkillGemList. nil if the generator supports it as the main skill, else the label suffix.
local function unsupportedLabel(skill)
	for _, name in ipairs(Supported.comingSoonTypes) do
		if skill.types[name] then
			return COMING_SOON
		end
	end
	if not GemPlanner.IsMainSkill(skill) then
		return NOT_MAIN
	end
end

---@class BuildWizardTab: ControlHost, Control
local BuildWizardTabClass = newClass("BuildWizardTab", "ControlHost", "Control")

function BuildWizardTabClass:BuildWizardTab(build)
	self:ControlHost()
	self:Control()
	self.build = build
	local first = Supported.default
	-- league stays nil until the trade site's list arrives (then: newest league) or a saved build sets it
	self.input = { class = first.class, ascendancy = first.ascendancy, skill = first.skill }
	self.leagues = { }
	self.unknownNodes = { }

	self.selfTestOk, self.selfTestProblems = Adapter.SelfTest(build)
	self.controls.status = new("LabelControl"):LabelControl({ "TOPLEFT", self, "TOPLEFT" }, { 8, 8, 0, 16 }, function()
		return self:StatusText()
	end)
	if not self.selfTestOk then
		ConPrintf("Build Wizard self-test failed:\n%s", table.concat(self.selfTestProblems, "\n"))
		return self
	end

	self.classList = Adapter.ClassList(build)
	self.skillList = Adapter.SkillGemList(build)

	self.controls.classLabel = new("LabelControl"):LabelControl({ "TOPLEFT", self, "TOPLEFT" }, { 8, 40, 0, 16 }, "^7Class:")
	self.controls.classDrop = new("DropDownControl"):DropDownControl({ "TOPLEFT", self.controls.classLabel, "TOPLEFT" }, { 110, 0, 250, 18 }, { }, function(_, value)
		self.input.class = value.name
		self.input.ascendancy = nil
		self:RefreshPickers()
		self.modFlag = true
	end, "Your character's class. Every class can use every skill.")

	self.controls.ascendLabel = new("LabelControl"):LabelControl({ "TOPLEFT", self.controls.classLabel, "TOPLEFT" }, { 0, 26, 0, 16 }, "^7Ascendancy:")
	self.controls.ascendDrop = new("DropDownControl"):DropDownControl({ "TOPLEFT", self.controls.ascendLabel, "TOPLEFT" }, { 110, 0, 250, 18 }, { }, function(_, value)
		self.input.ascendancy = value.name
		self.modFlag = true
	end, "A specialisation of your class, unlocked during the campaign. Each one has its own small passive tree.\n\"Pick for me\" builds the endgame with each one and keeps the one Path of Building rates best.")

	self.controls.skillLabel = new("LabelControl"):LabelControl({ "TOPLEFT", self.controls.ascendLabel, "TOPLEFT" }, { 0, 26, 0, 16 }, "^7Main skill:")
	self.controls.skillDrop = new("DropDownControl"):DropDownControl({ "TOPLEFT", self.controls.skillLabel, "TOPLEFT" }, { 110, 0, 420, 18 }, { }, function(_, value)
		self.input.skill = value.name
		self.modFlag = true
	end, "The skill the whole build is planned around. Type to search.\n"
		.. "Tier: higher tiers unlock later in the campaign.\n"
		.. "The weapon shown is the weapon type the skill needs.")

	self.controls.leagueLabel = new("LabelControl"):LabelControl({ "TOPLEFT", self.controls.skillLabel, "TOPLEFT" }, { 0, 26, 0, 16 }, "^7Trade league:")
	self.controls.leagueDrop = new("DropDownControl"):DropDownControl({ "TOPLEFT", self.controls.leagueLabel, "TOPLEFT" }, { 110, 0, 250, 18 }, { }, function(_, value)
		self.input.league = value
		self.modFlag = true
	end, "The trade league this build is for. The wizard assumes you can buy items, but never assumes prices.\n"
		.. "The list comes from the trade site, newest league first.")
	self.controls.leagueNote = new("LabelControl"):LabelControl({ "LEFT", self.controls.leagueDrop, "RIGHT" }, { 8, 0, 0, 14 }, function()
		return self.leagueNote or ""
	end)

	self.controls.generate = new("ButtonControl"):ButtonControl({ "TOPLEFT", self.controls.leagueLabel, "TOPLEFT" }, { 0, 36, 120, 24 }, "Generate", function()
		self:Generate()
	end)
	self.controls.generate.enabled = function()
		return self:IsSelectionSupported()
	end
	self.controls.generate.tooltipText = "Adds a ready-made setup for Act 1 and one for Endgame, each with its own passive tree, gems, gear and settings.\n"
		.. "The Notes tab explains every choice."
	self.controls.generateNote = new("LabelControl"):LabelControl({ "LEFT", self.controls.generate, "RIGHT" }, { 10, 0, 0, 14 },
		"^8Generating takes a few minutes. Path of Building will look frozen until it finishes.")
	self.controls.result = new("LabelControl"):LabelControl({ "TOPLEFT", self.controls.generate, "TOPLEFT" }, { 0, 34, 0, 16 }, function()
		return self.resultText or ""
	end)

	self:RefreshPickers()
	return self
end

-- Rebuilds the three lists from the current input and selects the current values.
function BuildWizardTabClass:RefreshPickers()
	local classItems, ascendItems, skillItems = { }, { }, { }
	local classEntry
	for _, class in ipairs(self.classList) do
		t_insert(classItems, { label = class.name, name = class.name })
		if class.name == self.input.class then
			classEntry = class
		end
	end
	for _, name in ipairs(classEntry and classEntry.ascendancies or { }) do
		t_insert(ascendItems, { label = name, name = name })
	end
	if classEntry then
		t_insert(ascendItems, { label = Planner.PICK_ASCENDANCY .. " ^8(tries each one, takes longer)", name = Planner.PICK_ASCENDANCY })
	end
	for _, skill in ipairs(self.skillList) do
		local detail = string.format("^7  -  Tier %d, %s", skill.tier, skill.weapon or "no weapon requirement")
		t_insert(skillItems, { label = skill.name .. detail .. (unsupportedLabel(skill) or ""), name = skill.name })
	end
	self.input.ascendancy = self.input.ascendancy or (ascendItems[1] and ascendItems[1].name)

	self.controls.classDrop:SetList(classItems)
	self.controls.classDrop:SelByValue(self.input.class, "name")
	self.controls.ascendDrop:SetList(ascendItems)
	self.controls.ascendDrop:SelByValue(self.input.ascendancy, "name")
	self.controls.skillDrop:SetList(skillItems)
	self.controls.skillDrop:SelByValue(self.input.skill, "name")
	self:RefreshLeagues()
end

-- The fetched list, plus a saved league that isn't in it (e.g. a league that has ended), so a saved choice is never lost.
function BuildWizardTabClass:RefreshLeagues()
	local list = { }
	for _, league in ipairs(self.leagues) do
		t_insert(list, league)
	end
	if self.input.league and not isValueInArray(list, self.input.league) then
		t_insert(list, 1, self.input.league)
	end
	self.input.league = self.input.league or list[1]
	self.controls.leagueDrop:SetList(list)
	self.controls.leagueDrop:SelByValue(self.input.league)
end

-- Asks the trade site for the league list once, the first time the tab is shown (not on every build load).
function BuildWizardTabClass:StartLeagueFetch()
	if self.leagueFetchStarted then
		return
	end
	self.leagueFetchStarted = true
	self.leagueNote = "^8Loading leagues..."
	local ok, err = pcall(Adapter.FetchTradeLeagues, function(leagues, errMsg)
		self.leagues = leagues
		self.leagueNote = errMsg and "^8Couldn't reach the trade site, showing the permanent leagues." or nil
		self:RefreshLeagues()
	end)
	if not ok then
		ConPrintf("Build Wizard league fetch failed: %s", tostring(err))
		self.leagues = { "Standard", "Hardcore" }
		self.leagueNote = "^8Couldn't reach the trade site, showing the permanent leagues."
		self:RefreshLeagues()
	end
end

-- Runs the generator. Any wizard error becomes a message here; it never reaches PoB (upstream-compatibility rule 3).
function BuildWizardTabClass:Generate()
	local ok, result = pcall(Planner.Generate, self.build, copyTable(self.input))
	if ok then
		self.resultText = string.format("^2Done: %d loadouts added (%s) and \"%s\" is loaded. ^7Open the Notes tab to see what to do.", #result.stages, result.ascendancy, result.stages[1].title)
	else
		ConPrintf("Build Wizard generation failed: %s", tostring(result))
		-- shortcut: a failed run can leave the loadouts it already made; remove them automatically when regenerate lands
		self.resultText = "^1Couldn't generate this build. ^7Try a different skill or ascendancy.\n^8Details: " .. tostring(result):gsub("^[^\n]-%.lua:%d+: ", "")
			.. "^7\nLoadouts it already added are named like \"01 Act 1 (level 14)\". Delete them first: open the loadout dropdown at the top, choose \"Manage\", then try again."
	end
end

function BuildWizardTabClass:IsSelectionSupported()
	for _, skill in ipairs(self.skillList) do
		if skill.name == self.input.skill then
			return self.input.class ~= nil and self.input.ascendancy ~= nil and not unsupportedLabel(skill)
		end
	end
	return false
end

function BuildWizardTabClass:StatusText()
	if not self.selfTestOk then
		return "^1The Build Wizard needs an update for this version of Path of Building. Your builds and Path of Building are unaffected. Check for a newer Build Wizard release."
	end
	if not self:IsSelectionSupported() then
		return "^7Pick a class, an ascendancy and a main skill. ^8The wizard can't build around this skill yet: pick one with nothing in brackets after its name."
	end
	return "^7Ready: press Generate, or change the choices below first."
end

-- Inputs live in a <BuildWizard> section. Child nodes we don't know (from a newer wizard) are kept untouched.
function BuildWizardTabClass:Load(xml)
	local a = xml.attrib or { }
	self.input.class = a.class or self.input.class
	self.input.ascendancy = a.ascendancy or self.input.ascendancy
	self.input.skill = a.skill or self.input.skill
	self.input.league = a.league or self.input.league
	self.unknownNodes = { }
	for _, node in ipairs(xml) do
		t_insert(self.unknownNodes, node)
	end
	if self.selfTestOk then
		self:RefreshPickers()
	end
	self.modFlag = false
end

function BuildWizardTabClass:Save(xml)
	xml.attrib = {
		class = self.input.class,
		ascendancy = self.input.ascendancy,
		skill = self.input.skill,
		league = self.input.league,
	}
	for _, node in ipairs(self.unknownNodes) do
		t_insert(xml, node)
	end
	self.modFlag = false
end

function BuildWizardTabClass:Draw(viewPort, inputEvents)
	self.x = viewPort.x
	self.y = viewPort.y
	self.width = viewPort.width
	self.height = viewPort.height
	if self.selfTestOk then
		self:StartLeagueFetch()
	end
	self:ProcessControlsInput(inputEvents, viewPort)
	main:DrawBackground(viewPort)
	self:DrawControls(viewPort)
end
