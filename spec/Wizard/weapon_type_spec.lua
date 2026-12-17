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
	end)
end)
