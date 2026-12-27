--!strict
local ShotSelector = require("./ShotSelector")

local costs: ShotSelector.CostSettings = { terrainCost = 100, unframedCost = 50 }
local timing: ShotSelector.TimingSettings = { blockedDelay = 0.3, minShotTime = 1, minImprovement = 2 }

local function expect<T>(actual: T, expected: T, name: string)
	assert(actual == expected, `{name}: expected {tostring(expected)}, got {tostring(actual)}`)
end

-- Runs the selector over a list of costs of the current shot, one every 0.1 seconds
local function run(state: ShotSelector.State, seen: { number }): ShotSelector.State
	for _, cost in seen do
		state = ShotSelector.step(state, 0.1, cost)
	end
	return state
end

return {
	["cost: clear and framed is zero"] = function()
		expect(ShotSelector.cost(0, false, true, costs), 0, "clear")
	end,
	["cost: things that can fade beat a bad angle, and terrain is worst"] = function()
		local faded = ShotSelector.cost(5, false, true, costs)
		local unframed = ShotSelector.cost(0, false, false, costs)
		local terrain = ShotSelector.cost(0, true, true, costs)
		assert(0 < faded and faded < unframed and unframed < terrain, "order")
	end,
	["first: the earliest clear shot, else the least blocked"] = function()
		expect(ShotSelector.first({ 0, 0, 0 }), 1, "default")
		expect(ShotSelector.first({ 2, 0, 0 }), 2, "other shoulder")
		expect(ShotSelector.first({ 3, 2, 4 }), 2, "none clear")
	end,
	["isBlocked: at once if the first shot was already blocked"] = function()
		expect(ShotSelector.isBlocked(ShotSelector.start(2, timing), timing), true, "blocked")
		expect(ShotSelector.isBlocked(ShotSelector.start(0, timing), timing), false, "clear")
	end,
	["isBlocked: something passing by is ignored"] = function()
		local state = run(ShotSelector.start(0, timing), { 1, 1, 0, 1, 1, 0, 1 })
		expect(ShotSelector.isBlocked(state, timing), false, "short blocks")
		state = run(state, { 1, 1, 1 })
		expect(ShotSelector.isBlocked(state, timing), true, "lasting block")
	end,
	["isBlocked: a clear shot is not blocked even with no delay"] = function()
		local eager: ShotSelector.TimingSettings = { blockedDelay = 0, minShotTime = 0, minImprovement = 1 }
		expect(ShotSelector.isBlocked(ShotSelector.start(0, eager), eager), false, "clear")
	end,
	["maySwitch: only after the shot was held long enough"] = function()
		local state = run(ShotSelector.start(0, timing), { 1, 1, 1, 1, 1 })
		expect(ShotSelector.maySwitch(state, timing), false, "too soon")
		state = run(state, { 1, 1, 1, 1, 1, 1 })
		expect(ShotSelector.maySwitch(state, timing), true, "held")
	end,
	["stay: no new search for a while, but still blocked"] = function()
		local state = run(ShotSelector.start(1, timing), { 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1 })
		expect(ShotSelector.maySwitch(state, timing), true, "before")
		state = ShotSelector.stay(state)
		expect(ShotSelector.maySwitch(state, timing), false, "just searched")
		expect(ShotSelector.isBlocked(state, timing), true, "blockers stay faded")
		state = run(state, { 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1 })
		expect(ShotSelector.maySwitch(state, timing), true, "later")
	end,
	["better: a clear shot is never left"] = function()
		expect(ShotSelector.better(0, { 0, 0 }, timing), nil, "stay")
	end,
	["better: goes to a clear shot, but not for a small gain"] = function()
		expect(ShotSelector.better(1, { 1, 0 }, timing), 2 :: number?, "clear")
		expect(ShotSelector.better(3, { 3, 2 }, timing), nil, "slightly better")
		expect(ShotSelector.better(4, { 4, 2 }, timing), 2 :: number?, "clearly better")
	end,
}
