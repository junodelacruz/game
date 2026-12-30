--!strict
local AttackConfig = require("../../shared/Config/Attack")
local AttackLogic = require("./AttackLogic")

local function input(changes: { [string]: any }): AttackLogic.Input
	local value: any =
		{ mouseLocked = true, inHand = true, drawn = true, alive = true, typing = false, now = 10, readyAt = 10 }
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
			{ typing = true },
			{ readyAt = 10.1 },
		}
		for _, changes in cases do
			local key = next(changes)
			assert(not AttackLogic.canAttack(input(changes)), `attacked despite {key}`)
		end
	end,
	["plays the clip that fits the legs"] = function()
		assert(AttackLogic.clip(nil, false) == "stand", "expected the standing clip")
		assert(AttackLogic.clip(nil, true) == "run", "expected the running clip")
	end,
	["moving off turns a standing swing into a running one, and it stays one"] = function()
		assert(AttackLogic.clip("stand", false) == "stand", "changed without moving")
		assert(AttackLogic.clip("stand", true) == "run", "kept the lunge while moving")
		assert(AttackLogic.clip("run", false) == "run", "went back to the lunge")
	end,
	["the step eases between its keys and holds outside them"] = function()
		local keys = { { time = 1, distance = 0 }, { time = 2, distance = 4 }, { time = 3, distance = 4 } }
		for time, expected in { [0] = 0, [1] = 0, [1.25] = 0.625, [1.5] = 2, [2] = 4, [2.5] = 4, [9] = 4 } do
			local actual = AttackLogic.stepDistance(keys, time)
			assert(math.abs(actual - expected) < 1e-9, `{time}: {actual}, expected {expected}`)
		end
	end,
	["the configured step only goes forward and ends within the swing"] = function()
		local last = 0
		for frame = 0, 48 do
			local distance = AttackLogic.stepDistance(AttackConfig.step, frame / 60)
			assert(distance >= last, `moved back at frame {frame}`)
			last = distance
		end
		assert(AttackConfig.step[#AttackConfig.step].time <= AttackConfig.duration, "the step outlasts the swing")
	end,
}
