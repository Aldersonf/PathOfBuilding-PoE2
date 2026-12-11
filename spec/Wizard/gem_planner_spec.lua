-- Supports respect the spirit budget (CLAUDE.md rule 4): no support may push spirit reservation past what the character has.
local Adapter = LoadModule("Modules/Wizard/PoBAdapter")
local GemPlanner = LoadModule("Modules/Wizard/GemPlanner")
local ConfigPlanner = LoadModule("Modules/Wizard/ConfigPlanner")
local Stages = LoadModule("Data/Wizard/Stages")

describe("Wizard gem planner", function()
	before_each(function()
		newBuild()
	end)

	-- shortcut: no tier 1-5 support in PoB 0.24.0 raised a reservation over budget (checked on Raise Zombie), so this only
	-- checks the invariant with spirit fully used; add a rejecting case when a support that raises reservation appears.
	it("picks supports and stays within spirit when spirit is fully reserved", function()
		Adapter.SetCharacterLevel(build, 17)
		ConfigPlanner.SetCampaign(build, Stages.stages[1]) -- Act 1: one +30 spirit quest reward
		local group = GemPlanner.AddMainSkill(build, "Spark", 17)
		Adapter.AddSkillGroup(build, { { gemId = Adapter.FindGem(build, "Herald of Ice"), level = 1 } }, { label = "Herald" })
		local _, before = Adapter.Evaluator(build)
		assert.are.equal(0, before.spiritShort, "the herald fits Act 1's 30 spirit")
		local _, picks = GemPlanner.AddSupports(build, group, 2, 1)
		local _, after = Adapter.Evaluator(build)
		assert.is_true(#picks > 0)
		assert.are.equal(0, after.spiritShort)
	end)
end)

describe("Wizard temp-skill picker", function()
	before_each(function()
		newBuild()
	end)

	for _, case in ipairs({ { main = "Comet" }, { main = "Ball Lightning" }, { main = "Tornado Shot" } }) do
		it("puts a usable, same-weapon temp skill in the main slot for " .. case.main .. " at level 17", function()
			Adapter.SetCharacterLevel(build, 17)
			local group = GemPlanner.AddMainSkill(build, case.main, 17)
			local _, tempName = GemPlanner.UseTempSkillIfNeeded(build, group, case.main, 17)
			assert.is_string(tempName)
			local pick = Adapter.SkillInfo(build, Adapter.FindGem(build, tempName))
			assert.is_true(pick.unlockLevel <= 17)
			assert.are.equal(tempName, build.skillsTab.socketGroupList[1].gemList[1].nameSpec)
			local main = Adapter.SkillInfo(build, Adapter.FindGem(build, case.main))
			assert.is_true(main.unlockLevel > 17, case.main .. " should need a temp skill at 17")
			if main.weaponTypes then
				local shares = false
				for name in pairs(main.weaponTypes) do shares = shares or (pick.weaponTypes or { })[name] == true end
				assert.is_true(shares, pick.name .. " shares no weapon type with " .. case.main)
			else
				assert.is_nil(pick.weaponTypes)
			end
		end)
	end

	it("keeps the main skill once the character can use it", function()
		local _, tempName = GemPlanner.UseTempSkillIfNeeded(build, GemPlanner.AddMainSkill(build, "Spark", 1), "Spark", 1)
		assert.is_nil(tempName)
		local level = Adapter.SkillInfo(build, Adapter.FindGem(build, "Comet")).unlockLevel
		local _, cometTemp = GemPlanner.UseTempSkillIfNeeded(build, GemPlanner.AddMainSkill(build, "Comet", level), "Comet", level)
		assert.is_nil(cometTemp)
	end)
end)

describe("Wizard damage score", function()
	it("reads a minion main skill's damage (#48)", function()
		newBuild()
		Adapter.SetCharacterLevel(build, 30)
		Adapter.AddSkillGroup(build, { { gemId = Adapter.FindGem(build, "Raise Zombie"), level = 5 } }, { main = true })
		local _, stats = Adapter.Evaluator(build)
		assert.is_true(stats.dps > 0)
	end)
end)

describe("Wizard gear bases", function()
	it("leaves out Runeforged bases, which PoB knows by name, not tag (user decision on #10)", function()
		newBuild()
		local Solver = LoadModule("Data/Wizard/Solver")
		for _, slot in ipairs(Solver.gear.slots) do
			for _, baseId in ipairs(Adapter.BaseCandidates(build, slot, 100, Solver.gear.excludedBaseTags)) do
				assert.is_nil(Adapter.BaseName(build, baseId):find("^Runeforged "), slot .. ": " .. baseId)
			end
		end
	end)
end)
