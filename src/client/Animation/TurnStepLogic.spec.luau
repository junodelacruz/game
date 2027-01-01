--!strict
local TurnStepLogic = require("./TurnStepLogic")

local settings =
	{ authoredRate = 150, startRate = 30, stopRate = 15, minSpeed = 0.7, maxSpeed = 2.2, smoothTime = 0.05 }

return {
	["steps the way it turns, only while standing"] = function()
		assert(TurnStepLogic.pick(90, nil, true, settings) == "left", "wrong step or speed")
		assert(TurnStepLogic.pick(-90, nil, true, settings) == "right", "wrong step or speed")
		assert(TurnStepLogic.pick(90, "left", false, settings) == nil, "stepped while not standing")
		assert(TurnStepLogic.pick(0, "left", true, settings) == nil, "stepped while still")
	end,
	["a step under way goes on down to stopRate"] = function()
		assert(TurnStepLogic.pick(20, nil, true, settings) == nil, "too slow to start")
		assert(TurnStepLogic.pick(20, "left", true, settings) == "left", "stopped early")
		assert(TurnStepLogic.pick(-20, "left", true, settings) == nil, "kept the wrong way")
	end,
	["plays at the turn's speed, within the limits"] = function()
		assert(TurnStepLogic.speed(-150, settings) == 1, "wrong step or speed")
		assert(TurnStepLogic.speed(20, settings) == 0.7, "wrong step or speed")
		assert(TurnStepLogic.speed(900, settings) == 2.2, "wrong step or speed")
	end,
	["measures the turn the short way round, and averages it"] = function()
		local rate = TurnStepLogic.rate(0, 179, -179, 1 / 60, 0.05)
		assert(rate > 0 and rate < 120, `got {rate}`)
		for _ = 1, 60 do
			rate = TurnStepLogic.rate(rate, 0, 2, 1 / 60, 0.05)
		end
		assert(math.abs(rate - 120) < 1, "did not settle on the real rate")
		assert(TurnStepLogic.rate(50, 0, 10, 0, 0.05) == 50, "a frame with no time")
	end,
}
