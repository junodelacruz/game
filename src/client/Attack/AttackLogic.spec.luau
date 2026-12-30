--!strict
local AttackConfig = require("../../shared/Config/Attack")
local ComboRules = require("../../shared/Attack/ComboRules")
local AttackLogic = require("./AttackLogic")

local function nextStep(last: AttackLogic.Last?, now: number): number?
	return ComboRules.next(last, now, AttackConfig.combo)
end

local function click(state: AttackLogic.State, now: number): (AttackLogic.State, number?)
	return AttackLogic.advance(state, true, true, now, nextStep, #AttackConfig.combo.hits)
end

local function wait(state: AttackLogic.State, now: number, ready: boolean?): (AttackLogic.State, number?)
	return AttackLogic.advance(state, false, ready ~= false, now, nextStep, #AttackConfig.combo.hits)
end

local CHAIN = assert(AttackConfig.combo.hits[1].chainAt, "attack 1 does not chain") -- when attack 2 can start

local FRESH: AttackLogic.State = { buffered = false }

local function input(changes: { [string]: any }): AttackLogic.Input
	local value: any =
		{ mouseLocked = true, inHand = true, drawn = true, alive = true, grounded = true, typing = false }
	for key, changed in changes do
		value[key] = changed
	end
	return value
end

return {
	["attacks when everything is ready"] = function()
		assert(AttackLogic.canAttack(input({})), "expected an attack")
	end,
	["does not attack otherwise"] = function()
		local cases: { { [string]: any } } = {
			{ mouseLocked = false },
			{ inHand = false },
			{ drawn = false },
			{ alive = false },
			{ grounded = false },
			{ typing = true },
		}
		for _, changes in cases do
			local key = next(changes)
			assert(not AttackLogic.canAttack(input(changes)), `attacked despite {key}`)
		end
	end,
	["a click starts the first attack"] = function()
		local _, step = click(FRESH, 10)
		assert(step == 1, "expected step 1")
	end,
	["a click during a swing waits for the chain to open"] = function()
		local state = click(FRESH, 10)
		local waiting, step = click(state, 10.2)
		assert(step == nil and waiting.buffered, "expected the click to wait")
		local still, early = wait(waiting, 10 + CHAIN - 0.05)
		assert(early == nil and still.buffered, "too soon")
		local after, second = wait(still, 10 + CHAIN + 0.01)
		assert(second == 2 and not after.buffered, "expected step 2, once")
	end,
	["only one click waits"] = function()
		local state = click(FRESH, 10)
		state = click(state, 10.1)
		state = click(state, 10.2)
		state = wait(state, 10 + CHAIN + 0.01)
		local _, step = wait(state, 11.5)
		assert(step == nil, "the second extra click was kept")
	end,
	["a click during the finisher is not kept"] = function()
		local last = { step = #AttackConfig.combo.hits, startedAt = 10 }
		local state, step = click({ last = last, buffered = false }, 10.5)
		assert(step == nil and not state.buffered, "the click was kept")
		local _, later = wait(state, 12)
		assert(later == nil, "attacked by itself")
	end,
	["a waiting click is dropped when the player cannot attack"] = function()
		local state = click(click(FRESH, 10), 10.2)
		local dropped = wait(state, 10.3, false)
		local _, step = wait(dropped, 10 + CHAIN + 0.01)
		assert(step == nil, "the click survived")
	end,
	["without a click nothing starts"] = function()
		local _, step = wait(FRESH, 10)
		assert(step == nil, "attacked by itself")
	end,
	["the step eases between its keys and holds outside them"] = function()
		local keys = { { time = 1, distance = 0 }, { time = 2, distance = 4 }, { time = 3, distance = 4 } }
		for time, expected in { [0] = 0, [1] = 0, [1.25] = 0.625, [1.5] = 2, [2] = 4, [2.5] = 4, [9] = 4 } do
			local actual = AttackLogic.stepDistance(keys, time)
			assert(math.abs(actual - expected) < 1e-9, `{time}: {actual}, expected {expected}`)
		end
	end,
	["the clip fades in slower the later a click continues the combo"] = function()
		local last = { duration = 1, chainAt = 0.5 }
		for since, expected in { [0.4] = 0.05, [0.5] = 0.05, [0.75] = 0.1, [1] = 0.15, [1.3] = 0.15 } do
			local actual = AttackLogic.fadeInTime(2, since, last, 0.05, 0.15)
			assert(math.abs(actual - expected) < 1e-9, `{since}: {actual}, expected {expected}`)
		end
	end,
	["the first attack always fades in fast"] = function()
		local finisher = { duration = 1 }
		assert(AttackLogic.fadeInTime(1, 5, { duration = 1, chainAt = 0.5 }, 0.05, 0.15) == 0.05, "after a pause")
		assert(AttackLogic.fadeInTime(1, 1, finisher, 0.05, 0.15) == 0.05, "after the finisher")
		assert(AttackLogic.fadeInTime(1, 0, nil, 0.05, 0.15) == 0.05, "with nothing before it")
	end,
	["moving cuts a swing short only once it is returning to the idle"] = function()
		local hit = { chainAt = 0.5 }
		assert(not AttackLogic.canRecover(0.4, hit, true, false), "during the swing")
		assert(AttackLogic.canRecover(0.5, hit, true, false), "at chainAt")
		assert(not AttackLogic.canRecover(0.6, hit, false, false), "without moving")
		assert(not AttackLogic.canRecover(0.6, hit, true, true), "with a click waiting")
		assert(AttackLogic.canRecover(0.7, { recoverAt = 0.7 }, true, false), "the finisher")
		assert(not AttackLogic.canRecover(9, {}, true, false), "with no time set")
	end,
	["config: moving cannot cut a swing before it lands or its step is over"] = function()
		for number, hit in AttackConfig.combo.hits do
			local from: number =
				assert((hit :: any).chainAt or (hit :: any).recoverAt, `attack {number} never recovers`)
			assert(hit.hitTime < from and hit.step[#hit.step].time <= from, `attack {number} is cut too early`)
			assert(from <= hit.duration, `attack {number} recovers after it ends`)
		end
	end,
	["config: each step only goes forward and is over before it can be cut"] = function()
		for number, hit in AttackConfig.combo.hits do
			local last = hit.step[1]
			for _, key in hit.step do
				assert(key.distance >= last.distance and key.time >= last.time, `attack {number} goes back`)
				last = key
			end
			local chainAt: number? = (hit :: any).chainAt
			assert(last.time <= (chainAt or hit.duration), `attack {number}'s step is cut short`)
		end
	end,
}
