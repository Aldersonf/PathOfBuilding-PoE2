-- Build Wizard: passive tree per stage (see .claude/skills/passive-pathing). Crude Phase 1 version: greedy by
-- score gain per point, every candidate scored by PoB. The look-ahead and refund rules arrive in Phase 3.
local Adapter = LoadModule("Modules/Wizard/PoBAdapter")
local Score = LoadModule("Modules/Wizard/Score")
local Solver = LoadModule("Data/Wizard/Solver")

local TreePather = { }

-- Shortest paths from the allocated nodes to every node within maxLength points, through nodes `usable` allows.
-- Returns { [targetId] = { id, ... } } with each path ordered from the tree outwards. Neighbours in id order, so ties are stable.
local function paths(graph, usable, maxLength)
	local parent, depth, queue = { }, { }, { }
	local sources = { }
	for id, entry in pairs(graph) do
		if entry.allocated then
			table.insert(sources, id)
		end
	end
	table.sort(sources)
	for _, id in ipairs(sources) do
		depth[id] = 0
		table.insert(queue, id)
	end
	local head = 1
	while queue[head] do
		local id = queue[head]
		head = head + 1
		if depth[id] < maxLength then
			for _, other in ipairs(graph[id].links) do
				if depth[other] == nil and usable(other) then
					depth[other] = depth[id] + 1
					parent[other] = id
					table.insert(queue, other)
				end
			end
		end
	end
	local result = { }
	for id, d in pairs(depth) do
		if d > 0 then
			local path, at = { }, id
			while depth[at] > 0 do
				table.insert(path, 1, at)
				at = parent[at]
			end
			result[id] = path
		end
	end
	return result
end

-- Spends up to `budget` points. ascendancy: spend ascendancy points instead of main tree points.
-- allowed: optional set of node ids; only those may be allocated (earlier stages are subsets of the endgame tree).
-- Returns a list of { id, name, gain } for each target picked, for the Notes "why".
function TreePather.Solve(build, budget, ascendancy, allowed, style)
	local picks = { }
	while true do
		local used, ascUsed = Adapter.PassivePointsUsed(build)
		local left = budget - (ascendancy and ascUsed or used)
		if left <= 0 then
			break
		end
		local graph = Adapter.PassiveGraph(build)
		local function usable(id)
			local entry = graph[id]
			return not entry.allocated and (entry.ascendancy ~= nil) == (ascendancy == true) and (not allowed or allowed[id])
		end
		local evaluate, current = Adapter.Evaluator(build)
		local best
		local targets = { }
		for id, path in pairs(paths(graph, usable, math.min(left, Solver.tree.maxPathLength))) do
			table.insert(targets, { id = id, path = path })
		end
		table.sort(targets, function(a, b) return a.id < b.id end)
		for _, target in ipairs(targets) do
			local stats = evaluate({ nodes = target.path })
			local gain = Score.Gain(stats, current, style) / #target.path
			if gain > 0 and (not best or gain > best.gain) then
				best = { id = target.id, path = target.path, gain = gain, stats = stats }
			end
		end
		if not best then
			break -- nothing left that PoB shows a gain for; the points stay unspent and the Notes say so
		end
		Adapter.AllocateNodes(build, best.path)
		table.insert(picks, { id = best.id, name = graph[best.id].name, gain = best.gain, points = #best.path, effect = Score.Effect(best.stats, current) })
	end
	return picks
end

-- Each allocated attribute node takes whichever attribute PoB scores best for the build.
function TreePather.ChooseAttributes(build, style)
	local graph = Adapter.PassiveGraph(build)
	local ids = { }
	for id, entry in pairs(graph) do
		if entry.allocated and entry.attribute then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	for _, id in ipairs(ids) do
		local best, bestStats
		for _, attribute in ipairs({ "Str", "Dex", "Int" }) do
			Adapter.SwitchAttributeNode(build, id, attribute)
			local _, stats = Adapter.Evaluator(build)
			if not best or Score.Deficit(stats) < Score.Deficit(bestStats)
				or (Score.Deficit(stats) == Score.Deficit(bestStats) and Score.Gain(stats, bestStats, style) > 0) then
				best, bestStats = attribute, stats
			end
		end
		Adapter.SwitchAttributeNode(build, id, best)
	end
end

return TreePather
