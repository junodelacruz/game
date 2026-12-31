--!strict
local ClipSpeed = require("./ClipSpeed")

local RUN = { referenceSpeed = 16, referenceRate = 1.25, referenceHipHeight = 2 }

local function near(actual: number, expected: number): boolean
	return math.abs(actual - expected) < 1e-9
end

return {
	["windUp: the clip hits when the wind-up ends"] = function()
		assert(near(ClipSpeed.windUp(9 / 30, 0.6), 0.5), "expected half speed")
		assert(near(ClipSpeed.windUp(0.3, 0.3), 1), "expected normal speed")
		assert(near(ClipSpeed.windUp(0.3, 0.7) * 0.7, 0.3), "expected the clip to be at its hit")
	end,
	["run: follows the speed and the length of the legs"] = function()
		assert(near(ClipSpeed.run(16, 2, RUN), 1.25), "expected the reference rate")
		assert(near(ClipSpeed.run(8, 2, RUN), 0.625), "half as fast")
		assert(near(ClipSpeed.run(16, 4, RUN), 0.625), "legs twice as long")
	end,
}
