--!strict
local ClipSpeed = require("./ClipSpeed")

local RUN = { referenceSpeed = 16, referenceRate = 1.25, referenceHipHeight = 2 }

local function near(actual: number, expected: number): boolean
	return math.abs(actual - expected) < 1e-9
end

return {
	["swing: rises to the raised pose, holds it, then strikes to hit on time"] = function()
		local windUp, hold, strike, hitTime = 0.5, 0.25, 4 / 30, 9 / 30
		local function speed(elapsed: number): number
			return ClipSpeed.swing(elapsed, windUp, hold, strike, hitTime)
		end
		local raised = hitTime - strike
		assert(near(speed(0) * (windUp - strike), raised), "expected to reach the pose")
		assert(speed(windUp - strike + 0.01) == 0 and speed(windUp + hold - strike - 0.01) == 0, "expected a hold")
		assert(speed(windUp + hold - strike) == 1, "expected the strike")
		assert(near(raised + strike, hitTime), "expected the hit at the end")
	end,
	["swing: no hold goes straight from the rise to the strike"] = function()
		assert(ClipSpeed.swing(0.37, 0.5, 0, 4 / 30, 9 / 30) == 1, "expected the strike")
	end,
	["position: rises, holds, and reaches the clip's hit at the swing's hit"] = function()
		local windUp, hold, strike, hitTime = 0.5, 0.25, 4 / 30, 9 / 30
		local function position(elapsed: number): number
			return ClipSpeed.position(elapsed, windUp, hold, strike, hitTime)
		end
		local raised = hitTime - strike
		assert(position(-0.1) == 0 and position(0) == 0, "expected the start")
		assert(near(position((windUp - strike) / 2), raised / 2), "expected half way up")
		assert(near(position(windUp - strike), raised) and near(position(windUp + hold - strike), raised), "hold")
		assert(near(position(windUp + hold), hitTime), "expected the hit")
	end,
	["position: moves at the speed that swing gives"] = function()
		local windUp, hold, strike, hitTime = 0.65, 0.3, 4 / 30, 9 / 30
		local step = 0.001
		for _, elapsed in { 0.2, 0.6, 0.9 } do
			local moved = ClipSpeed.position(elapsed + step, windUp, hold, strike, hitTime)
				- ClipSpeed.position(elapsed, windUp, hold, strike, hitTime)
			assert(near(moved / step, ClipSpeed.swing(elapsed, windUp, hold, strike, hitTime)), `at {elapsed}`)
		end
	end,
	["legsShow: not while it runs in, but standing, in the lunge and after the hit"] = function()
		assert(not ClipSpeed.legsShow(0.5, 0.35, 16, 0.75), "expected the run while it runs in")
		assert(ClipSpeed.legsShow(0.5, 0.35, 0.5, 0.75), "expected the attack's legs while it stands")
		assert(ClipSpeed.legsShow(0.35, 0.35, 16, 0.75), "expected them from the start of the lunge")
		assert(ClipSpeed.legsShow(-0.2, 0.35, 16, 0.75), "expected them after the hit")
	end,
	["run: follows the speed and the length of the legs"] = function()
		assert(near(ClipSpeed.run(16, 2, RUN), 1.25), "expected the reference rate")
		assert(near(ClipSpeed.run(8, 2, RUN), 0.625), "half as fast")
		assert(near(ClipSpeed.run(16, 4, RUN), 0.625), "legs twice as long")
	end,
}
