-- Generating the same input twice gives byte-identical build XML (build-validation: determinism).
-- Tagged slow (two full generations): `bash scripts/run-tests.sh --tags=slow ../spec/Wizard`. Run before every release.
local Planner = LoadModule("Modules/Wizard/Planner")
local Adapter = LoadModule("Modules/Wizard/PoBAdapter")

describe("Wizard determinism #slow", function()
	it("same input, same build", function()
		local input = { class = "Sorceress", ascendancy = "Stormweaver", skill = "Spark", league = "Standard" }
		local xml = { }
		for run = 1, 2 do
			newBuild()
			Planner.Generate(build, input)
			xml[run] = Adapter.SaveXML(build, "determinism")
		end
		if xml[1] ~= xml[2] then
			local a, b = { }, { }
			for line in xml[1]:gmatch("[^\n]+") do table.insert(a, line) end
			for line in xml[2]:gmatch("[^\n]+") do table.insert(b, line) end
			for i = 1, math.max(#a, #b) do
				assert.are.equal(a[i], b[i], "first difference at XML line " .. i)
			end
		end
		assert.are.equal(xml[1], xml[2])
	end)
end)
