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

-- input.ascendancy value that makes Generate try every ascendancy of the class and keep the one PoB scores best (#15)
Planner.PICK_ASCENDANCY = "Pick for me"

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

-- allowed: node ids the tree may use (nil = any). weaponTypes: Adapter.WeaponTypes of the endgame (nil = any weapon). style: one of Solver.defenceStyles. title: loadout title (default: the stage's).
function Planner.SolveStage(build, input, index, stage, allowed, style, title, weaponTypes)
	local level = Planner.StageLevel(stage)
	style = style or Solver.defenceStyles[1]
	local result = { title = title or Planner.StageTitle(index, stage), level = level, stage = stage, style = style }
	Adapter.NewStageLoadout(build, result.title)
	Adapter.SetClass(build, input.class, stage.ascendancyPoints > 0 and input.ascendancy or nil)
	Adapter.SetCharacterLevel(build, level)
	ConfigPlanner.SetCampaign(build, stage)

	local group
	group = GemPlanner.AddMainSkill(build, input.skill, level)
	-- weapon before temp skill, supports and tree: attacks do no damage without one
	GearSolver.EquipWeaponBases(build, level, stage.itemRarity, style, weaponTypes)
	result.skillWhy, result.tempSkill = GemPlanner.UseTempSkillIfNeeded(build, group, input.skill, level)
	if result.tempSkill then
		result.unlockLevel = Adapter.SkillInfo(build, Adapter.FindGem(build, input.skill)).unlockLevel
	end
	result.supportWhys, result.supports = GemPlanner.AddSupports(build, group, stage.supportSockets, Planner.MaxSupportTier(stage), style)

	result.budget = Adapter.PassivePointBudget(build, level, stage.areaLevel)
	result.weaponSetPoints = Adapter.WeaponSetPointsReached(build, stage.areaLevel)
	result.treePicks = TreePather.Solve(build, result.budget, false, allowed, style)
	result.ascendancyPicks = stage.ascendancyPoints > 0 and TreePather.Solve(build, stage.ascendancyPoints, true, allowed, style) or { }
	TreePather.ChooseAttributes(build, style)
	result.pointsUsed = Adapter.PassivePointsUsed(build)

	result.gear = GearSolver.Solve(build, level, stage.itemRarity, stage.resCapRequired, style, weaponTypes)
	result.questWhys = ConfigPlanner.ChooseQuestRewards(build, stage, style)
	local unproven
	result.configEvidence, unproven = ConfigPlanner.Evidence(build, stage)
	-- rule 7: no Configuration tab option without a proven source
	assert(#unproven == 0, result.title .. ": config options with no proven source: " .. table.concat(unproven, ", "))
	local _, stats = Adapter.Evaluator(build)
	result.stats = stats
	return result
end

-- input: { class, ascendancy, skill, league }; ascendancy may be Planner.PICK_ASCENDANCY. Adds one loadout per stage to
-- the build and writes the Notes. Returns { stages = { result, ... }, ascendancy = the one used } in stage order.
-- Raises with a plain message if a stage can't be built.
function Planner.Generate(build, input)
	local stages = Stages.stages
	for index, stage in ipairs(stages) do
		if Adapter.HasLoadout(build, Planner.StageTitle(index, stage)) then
			error("this build already has the wizard's loadouts. Start a new build (or delete them) to generate again.", 0)
		end
	end
	local results = { }
	-- endgame once per ascendancy and defence style, each in a trial loadout; PoB's whole-build score picks the one kept
	local ascendancies = { input.ascendancy }
	if input.ascendancy == Planner.PICK_ASCENDANCY then
		for _, class in ipairs(Adapter.ClassList(build)) do
			if class.name == input.class then
				ascendancies = class.ascendancies
			end
		end
	end
	local final = Planner.StageTitle(#stages, stages[#stages])
	local trials = { }
	for _, ascendancy in ipairs(ascendancies) do
		local trialInput = setmetatable({ ascendancy = ascendancy }, { __index = input })
		for _, style in ipairs(Solver.defenceStyles) do
			local trial = Planner.SolveStage(build, trialInput, #stages, stages[#stages], nil, style, final .. " - trying " .. ascendancy .. ", " .. style.name)
			trial.ascendancy = ascendancy
			table.insert(trials, trial)
		end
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
			table.insert(best.alternatives, { style = trial.style, ascendancy = trial.ascendancy, stats = trial.stats })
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
	local weaponTypes = Adapter.WeaponTypes(build)
	local chosen = setmetatable({ ascendancy = best.ascendancy, picked = #ascendancies > 1 }, { __index = input })
	for index = #stages - 1, 1, -1 do
		results[index] = Planner.SolveStage(build, chosen, index, stages[index], endgameTree, best.style, nil, weaponTypes)
	end
	Adapter.UseAutoLevel(build)
	Adapter.ActivateLoadout(build, results[1].title)
	Adapter.SetNotes(build, Explain.Notes(chosen, results))
	return { stages = results, ascendancy = best.ascendancy }
end

return Planner
