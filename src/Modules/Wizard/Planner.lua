-- Build Wizard: one full generation run. Endgame is solved first; earlier stages use subsets of its tree (CLAUDE.md rule 5).
-- Each stage becomes a PoB loadout (its own tree, skills, items and config), titled so the stages sort in order.
local Adapter = LoadModule("Modules/Wizard/PoBAdapter")
local Stages = LoadModule("Data/Wizard/Stages")
local ConfigPlanner = LoadModule("Modules/Wizard/ConfigPlanner")
local GemPlanner = LoadModule("Modules/Wizard/GemPlanner")
local TreePather = LoadModule("Modules/Wizard/TreePather")
local GearSolver = LoadModule("Modules/Wizard/GearSolver")
local Explain = LoadModule("Modules/Wizard/Explain")
local Score = LoadModule("Modules/Wizard/Score")
local Solver = LoadModule("Data/Wizard/Solver")

local Planner = { }

function Planner.StageLevel(stage)
	return stage.charLevel or (stage.areaLevel + Stages.overLevel)
end

-- Highest support gem tier available once the stage's area level is reached (Stages.supportTiers).
function Planner.MaxSupportTier(stage)
	local tier = 0
	for _, step in ipairs(Stages.supportTiers) do
		if stage.areaLevel >= step.areaLevel then
			tier = math.max(tier, step.tier)
		end
	end
	return tier
end

function Planner.StageTitle(index, stage)
	return string.format("%02d %s (level %d)", index, stage.name, Planner.StageLevel(stage))
end

-- allowed: node ids the tree may use (nil = any). style: one of Solver.defenceStyles. title: loadout title (default: the stage's).
function Planner.SolveStage(build, input, index, stage, allowed, style, title)
	local level = Planner.StageLevel(stage)
	style = style or Solver.defenceStyles[1]
	local result = { title = title or Planner.StageTitle(index, stage), level = level, stage = stage, style = style }
	Adapter.NewStageLoadout(build, result.title)
	Adapter.SetClass(build, input.class, stage.ascendancyPoints > 0 and input.ascendancy or nil)
	Adapter.SetCharacterLevel(build, level)
	ConfigPlanner.SetCampaign(build, stage)

	local group
	group, result.skillWhy, result.tempSkill = GemPlanner.AddMainSkill(build, input.skill, level)
	result.supportWhys, result.supports = GemPlanner.AddSupports(build, group, stage.supportSockets, Planner.MaxSupportTier(stage), style)

	result.budget = Adapter.PassivePointBudget(build, level, stage.areaLevel)
	result.treePicks = TreePather.Solve(build, result.budget, false, allowed, style)
	result.ascendancyPicks = stage.ascendancyPoints > 0 and TreePather.Solve(build, stage.ascendancyPoints, true, nil, style) or { }
	TreePather.ChooseAttributes(build, style)
	result.pointsUsed = Adapter.PassivePointsUsed(build)

	result.gear = GearSolver.Solve(build, level, stage.itemRarity, stage.resCapRequired, style)
	result.questWhys = ConfigPlanner.ChooseQuestRewards(build, stage, style)
	local unproven
	result.configEvidence, unproven = ConfigPlanner.Evidence(build, stage)
	-- rule 7: no Configuration tab option without a proven source
	assert(#unproven == 0, result.title .. ": config options with no proven source: " .. table.concat(unproven, ", "))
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
	-- endgame once per defence style, each in a trial loadout; PoB's whole-build score (effective health) picks the one kept
	local final = Planner.StageTitle(#stages, stages[#stages])
	local trials = { }
	for _, style in ipairs(Solver.defenceStyles) do
		table.insert(trials, Planner.SolveStage(build, input, #stages, stages[#stages], nil, style, final .. " - trying " .. style.name))
	end
	local best = trials[1]
	for _, trial in ipairs(trials) do
		if Score.Gain(trial.stats, best.stats) > 0 then
			best = trial
		end
	end
	best.alternatives = { }
	for _, trial in ipairs(trials) do
		if trial ~= best then
			table.insert(best.alternatives, { style = trial.style, stats = trial.stats })
			Adapter.DeleteLoadout(build, trial.title, best.title)
		end
	end
	Adapter.RenameLoadout(build, best.title, final)
	Adapter.ActivateLoadout(build, final)
	best.title = final
	results[#stages] = best
	local endgameTree = { }
	for _, id in ipairs(Adapter.AllocatedNodeIds(build)) do
		endgameTree[id] = true
	end
	for index = #stages - 1, 1, -1 do
		results[index] = Planner.SolveStage(build, input, index, stages[index], endgameTree, best.style)
	end
	Adapter.UseAutoLevel(build)
	Adapter.ActivateLoadout(build, results[1].title)
	Adapter.SetNotes(build, Explain.Notes(input, results))
	return { stages = results }
end

return Planner
