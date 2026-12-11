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
		it("picks a usable, same-weapon, damaging temp skill for " .. case.main, function()
			Adapter.SetCharacterLevel(build, 17)
			local group = GemPlanner.AddMainSkill(build, case.main, 17)
			local pick = GemPlanner.PickTempSkill(build, group, case.main, 1, 17)
			assert.is_table(pick)
			assert.is_true(pick.tier <= 1)
			local main = Adapter.SkillInfo(build, Adapter.FindGem(build, case.main))
			if main.weaponTypes then
				local shares = false
				for name in pairs(main.weaponTypes) do shares = shares or (pick.weaponTypes or { })[name] == true end
				assert.is_true(shares, pick.name .. " shares no weapon type with " .. case.main)
			else
				assert.is_nil(pick.weaponTypes)
			end
		end)
	end
end)
