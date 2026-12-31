--!strict
local AttackConfig = require("../../shared/Config/Attack")
local ComboRules = require("../../shared/Attack/ComboRules")
local AttackLogic = require("./AttackLogic")

local function nextStep(last: AttackLogic.Last?, now: number): number?
	return ComboRules.next(last, now, AttackConfig.combo)
end

local function decide(ready: boolean, last: AttackLogic.Last?, now: number): (string, number?)
	return AttackLogic.decide(ready, last, now, nextStep, #AttackConfig.combo.hits)
end

local CHAIN = assert(AttackConfig.combo.hits[1].chainAt, "attack 1 does not chain") -- when attack 2 can start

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
		local verdict, step = decide(true, nil, 10)
		assert(verdict == "start" and step == 1, "expected step 1")
	end,
	["a click during a swing waits for the chain to open"] = function()
		local last = { step = 1, startedAt = 10 }
		assert(decide(true, last, 10 + CHAIN - 0.05) == "wait", "expected the click to wait")
		local verdict, step = decide(true, last, 10 + CHAIN + 0.01)
		assert(verdict == "start" and step == 2, "expected step 2")
	end,
	["a click too soon after the finisher is dropped"] = function()
		local last = { step = #AttackConfig.combo.hits, startedAt = 10 }
		assert(decide(true, last, 10.8) == "drop", "the click was kept")
	end,
	["a click is dropped when the player cannot attack"] = function()
		assert(decide(false, nil, 10) == "drop", "the click survived")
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
