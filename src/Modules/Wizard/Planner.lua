-- Build Wizard: one full generation run. Endgame is solved first; earlier stages use subsets of its tree (CLAUDE.md rule 5).
-- Each stage becomes a PoB loadout (its own tree, skills, items and config), titled so the stages sort in order.
local Adapter = LoadModule("Modules/Wizard/PoBAdapter")
local Stages = LoadModule("Data/Wizard/Stages")
local ConfigPlanner = LoadModule("Modules/Wizard/ConfigPlanner")
local GemPlanner = LoadModule("Modules/Wizard/GemPlanner")
local TreePather = LoadModule("Modules/Wizard/TreePather")
local GearSolver = LoadModule("Modules/Wizard/GearSolver")
local Explain = LoadModule("Modules/Wizard/Explain")

local Planner = { }

function Planner.StageLevel(stage)
	return stage.charLevel or (stage.areaLevel + Stages.overLevel)
end

function Planner.StageTitle(index, stage)
	return string.format("%02d %s (level %d)", index, stage.name, Planner.StageLevel(stage))
end

-- allowed: node ids the tree may use (nil = any)
function Planner.SolveStage(build, input, index, stage, allowed)
	local level = Planner.StageLevel(stage)
	local result = { title = Planner.StageTitle(index, stage), level = level, stage = stage }
	Adapter.NewStageLoadout(build, result.title)
	Adapter.SetClass(build, input.class, stage.ascendancyPoints > 0 and input.ascendancy or nil)
	Adapter.SetCharacterLevel(build, level)
	ConfigPlanner.SetCampaign(build, stage)

	local group
	group, result.skillWhy = GemPlanner.AddMainSkill(build, input.skill, level)
	result.supportWhys = GemPlanner.AddSupports(build, group, stage.supportSockets)

	result.budget = Adapter.PassivePointBudget(build, level, stage.areaLevel)
	result.treePicks = TreePather.Solve(build, result.budget, false, allowed)
	result.ascendancyPicks = stage.ascendancyPoints > 0 and TreePather.Solve(build, stage.ascendancyPoints, true) or { }
	TreePather.ChooseAttributes(build)
	result.pointsUsed = Adapter.PassivePointsUsed(build)

	result.gear = GearSolver.Solve(build, level, stage.itemRarity, stage.resCapRequired)
	result.questWhys = ConfigPlanner.ChooseQuestRewards(build, stage)
	local _, stats = Adapter.Evaluator(build)
	result.stats = stats
	return result
end

-- input: { class, ascendancy, skill, league }. Adds one loadout per stage to the build and writes the Notes.
-- Returns { stages = { result, ... } } in stage order. Raises with a plain message if a stage can't be built.
function Planner.Generate(build, input)
	local stages = Stages.stages
	for index, stage in ipairs(stages) do
		if Adapter.HasLoadout(build, Planner.StageTitle(index, stage)) then
			error("this build already has the wizard's loadouts. Start a new build (or delete them) to generate again.", 0)
		end
	end
	local results = { }
	results[#stages] = Planner.SolveStage(build, input, #stages, stages[#stages])
	local endgameTree = { }
	for _, id in ipairs(Adapter.AllocatedNodeIds(build)) do
		endgameTree[id] = true
	end
	for index = #stages - 1, 1, -1 do
		results[index] = Planner.SolveStage(build, input, index, stages[index], endgameTree)
	end
	Adapter.UseAutoLevel(build)
	Adapter.ActivateLoadout(build, results[1].title)
	Adapter.SetNotes(build, Explain.Notes(input, results))
	return { stages = results }
end

return Planner
