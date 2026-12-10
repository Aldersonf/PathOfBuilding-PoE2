-- Only PoBAdapter.lua may touch PoB internals (upstream-compatibility rule 1).
-- shortcut: a pattern net over code lines, not a parser; extend the list when a new internal shows up in review.
local FORBIDDEN = {
	"%f[%w_]build[%.:]",       -- the build object
	"Tab[%.:]",                -- treeTab, skillsTab, itemsTab, configTab, calcsTab, ...
	"%f[%w_]calcs[%.:]",       -- calc module
	"%f[%w_]main[%.:]",        -- PoB main object
	"%f[%w_]launch[%.:]",
	"%f[%w_]new%(",            -- PoB class constructor
	"%f[%w_]data[%.:]",        -- PoB game data (read it through the adapter)
	"%f[%w_]spec[%.:]",        -- passive spec
	"runCallback",
}

local function wizardModules()
	local files = { }
	-- lfs ships with busted; NewFileSearch is a no-op stub headless
	for name in require("lfs").dir("Modules/Wizard") do
		if name:match("%.lua$") and name ~= "PoBAdapter.lua" then
			table.insert(files, "Modules/Wizard/" .. name)
		end
	end
	table.sort(files)
	return files
end

describe("Wizard module boundary", function()
	it("finds the wizard modules", function()
		assert.is_true(#wizardModules() > 0)
	end)

	it("no wizard module other than PoBAdapter touches PoB internals", function()
		local violations = { }
		for _, path in ipairs(wizardModules()) do
			local lineNo = 0
			for line in io.lines(path) do
				lineNo = lineNo + 1
				local code = line:gsub("%-%-.*$", "")
				for _, pattern in ipairs(FORBIDDEN) do
					if code:find(pattern) then
						table.insert(violations, path .. ":" .. lineNo .. ": " .. line)
					end
				end
			end
		end
		assert.are.equal("", table.concat(violations, "\n"))
	end)

	it("catches a violation", function()
		assert.truthy(("local x = build.spec"):find(FORBIDDEN[1]))
	end)
end)
