--!strict
local Footwork = require("./Footwork")

local RULES: Footwork.Rules = {
	engageRange = 14,
	radius = 8,
	band = 2,
	retreatRadius = 11,
	retreatTime = 0.7,
	waitRadius = 12,
	speed = 0.5,
	acceleration = 5,
	switch = { min = 1, max = 2 },
	patience = { min = 1, max = 2 },
	whiff = { from = 0.3, to = 0.9 },
	afterRoll = { from = 0.3, to = 1 },
	heldGuard = 0.6,
	stareChance = 0,
	stareAfter = { min = 0.5, max = 0.5 },
	stareTime = { min = 2, max = 2 },
	stareBreakRange = 5.5,
	stareAnswer = 0.6,
	stareParryChance = 0.3,
}

local function zero(): number
	return 0
end

local function near(a: number, b: number)
	assert(math.abs(a - b) < 1e-6, `expected {b}, got {a}`)
end

local function step(state: Footwork.State, now: number, changes: { [string]: any }?): Footwork.State
	local situation: any = { distance = 8, rested = true }
	for key, value in changes or {} do
		situation[key] = value
	end
	return Footwork.step(state, now, situation, RULES, zero)
end

return {
	["openingOf: a stagger, a held guard, a swing's recovery and a roll's end"] = function()
		assert(Footwork.openingOf({}, RULES) == nil, "unexpected")
		assert(Footwork.openingOf({ staggered = true }, RULES) == "stagger", "unexpected")
		assert(Footwork.openingOf({ guardedFor = 0.6 }, RULES) == "guard", "unexpected")
		assert(Footwork.openingOf({ guardedFor = 0.5 }, RULES) == nil, "a fresh guard can parry")
		assert(Footwork.openingOf({ attackedAgo = 0.5 }, RULES) == "whiff", "unexpected")
		assert(Footwork.openingOf({ attackedAgo = 0.1 }, RULES) == nil, "the blade is still coming")
		assert(Footwork.openingOf({ attackedAgo = 2 }, RULES) == nil, "unexpected")
		assert(Footwork.openingOf({ rolledAgo = 0.5 }, RULES) == "roll", "unexpected")
	end,
	["step: it waits, then its patience runs out, so the fight goes on"] = function()
		local state = step(Footwork.new(), 10)
		assert(not state.committed, "unexpected")
		assert(step(state, 10.5) == state, "nothing changes while it waits")
		assert(step(state, 11).committed, "unexpected")
	end,
	["step: an opening or an answer to a hit sends it in at once"] = function()
		assert(step(Footwork.new(), 10, { opening = "whiff" }).committed, "unexpected")
		assert(step(Footwork.new(), 10, { urgent = true, rested = false }).committed, "unexpected")
	end,
	["step: it does not commit while it rests, nor from far off"] = function()
		assert(not step(Footwork.new(), 10, { rested = false, opening = "whiff" }).committed, "unexpected")
		assert(not step(Footwork.new(), 10, { distance = 15, opening = "whiff" }).committed, "unexpected")
	end,
	["step: it changes the way it circles only when its time is up"] = function()
		local state = step(Footwork.new(), 10)
		assert(state.side == -1 and state.sideUntil == 11, "unexpected")
		local later = Footwork.step(state, 11, { distance = 8, rested = false }, RULES, function()
			return 0.9
		end)
		assert(later.side == 1, "unexpected")
	end,
	["stare: it circles, then stands, and attacks when its time is up or the target comes close"] = function()
		local rules = table.clone(RULES)
		rules.stareChance = 1
		local function stare(state: Footwork.State, now: number, distance: number): Footwork.State
			return Footwork.step(state, now, { distance = distance, rested = true }, rules, zero)
		end
		local state = stare(Footwork.new(), 10, 8)
		assert(state.stareFrom == 10.5 and state.waitUntil == 12.5 and not state.staring, "not planned")
		state = stare(state, 10.5, 8)
		assert(state.staring and not state.committed, "not staring")
		assert(stare(state, 12, 8).staring, "it should go on standing")
		local over = stare(state, 12.5, 8)
		assert(over.committed and not over.staring, "it must not stall")
		assert(stare(state, 11, 5).committed, "the target came close")
		local left = stare(state, 11, 20)
		assert(not left.staring and left.waitUntil == nil, "too far to stare at")
	end,
	["afterSwing: it backs off and waits anew"] = function()
		local state = Footwork.afterSwing(Footwork.commit(Footwork.new()), 10, RULES)
		assert(not state.committed and state.waitUntil == nil and state.retreatUntil == 10.7, "unexpected")
		-- At its circling distance it now backs away from a target ahead (-z)
		local _, z = Footwork.direction(state, 10, 0, -8, RULES)
		assert(z > 0.85, "expected to back off")
		local _, later = Footwork.direction(state, 11, 0, -8, RULES)
		near(later, 0)
	end,
	["direction: sideways at its radius, to either side, and towards a far target"] = function()
		local state = Footwork.new() -- side 1: its right, +x with the target at -z
		local x, z = Footwork.direction(state, 0, 0, -8, RULES)
		near(x, 1)
		near(z, 0)
		local other = Footwork.flip(state, 0, RULES, zero)
		near((Footwork.direction(other, 0, 0, -8, RULES)), -1)
		local _, toward = Footwork.direction(state, 0, 0, -12, RULES)
		assert(toward < -0.8, "expected to close in")
		local length = math.sqrt(x * x + z * z)
		assert(length <= 1 + 1e-9, "unexpected")
		local nx, nz = Footwork.direction(state, 0, 0, 0, RULES)
		assert(nx == 0 and nz == 0, "unexpected")
	end,
	["step: out of turn it neither goes in nor waits, and keeps farther off"] = function()
		local state = step(Footwork.commit(Footwork.new()), 10, { waiting = true, urgent = true, opening = "whiff" })
		assert(state.waiting and not state.committed and state.waitUntil == nil, "unexpected")
		assert(step(state, 10.5, { waiting = true }) == state, "nothing changes while it waits")
		local _, z = Footwork.direction(state, 10, 0, -8, RULES)
		assert(z > 0.85, "expected to back off")
		local back = step(state, 10.6)
		assert(not back.waiting and back.waitUntil ~= nil, "its turn: it waits for an opening again")
	end,
	["smooth: turns the way it goes by no more than allowed"] = function()
		local x, z = Footwork.smooth(1, 0, -1, 0, 0.5)
		near(x, 0.5)
		near(z, 0)
		local a, b = Footwork.smooth(0, 0, 0.3, 0.4, 1)
		near(a, 0.3)
		near(b, 0.4)
	end,
}
