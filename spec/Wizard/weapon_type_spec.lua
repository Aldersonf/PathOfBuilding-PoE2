-- #52: the weapon type is solved at the endgame and kept in every earlier stage (leveling-plan: it only changes at a temp skill swap).
local Planner = LoadModule("Modules/Wizard/Planner")
local Adapter = LoadModule("Modules/Wizard/PoBAdapter")

describe("Wizard weapon type (Warrior / Titan / Earthquake)", function()
	it("is the same in every stage", function()
		newBuild()
		local plan = Planner.Generate(build, { class = "Warrior", ascendancy = "Titan", skill = "Earthquake", league = "Standard" })
		local endgame
		for index = #plan.stages, 1, -1 do
			Adapter.ActivateLoadout(build, plan.stages[index].title)
			local types = Adapter.WeaponTypes(build)
			endgame = endgame or types
			assert.are.same(endgame, types, plan.stages[index].title)
		end
		-- UX (A1): when the first loadout uses a temp skill, Start here says at which level to switch
		local notes = build.notesTab.controls.edit.buf
		assert.is_truthy(notes:find("Start here", 1, true))
		-- #26 policy A: every stage says how many points may be weapon-set only
		assert.is_truthy(notes:find("weapon-set passive nodes", 1, true))
		if plan.stages[1].tempSkill then
			assert.is_truthy(notes:find("needs character level %d+"))
		end
	end)
end)
