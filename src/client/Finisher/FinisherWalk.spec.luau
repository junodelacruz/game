--!strict
local FinisherWalk = require("./FinisherWalk")
local ImpactShape = require("./ImpactShape")
local Config = require("../../shared/Config/Finisher")

return {
	["a movement starts and ends gently"] = function()
		assert(FinisherWalk.progress(0, 1) == 0, "jumped")
		assert(FinisherWalk.progress(0.5, 1) == 0.5, "wrong halfway")
		assert(FinisherWalk.progress(0.1, 1) < 0.1, "starts at full speed")
		assert(FinisherWalk.progress(0.9, 1) > 0.9, "stops short")
		assert(FinisherWalk.progress(5, 1) == 1, "overshot")
	end,
	["a clip catches up over the time given"] = function()
		assert(FinisherWalk.catchUp(0, 1) == 1, "sped up for nothing")
		local speed = FinisherWalk.catchUp(0.25, 1)
		assert(speed * 1 == 1.25, "does not make up the freeze")
	end,
	["the configured walk is over before the blow"] = function()
		assert(Config.walk.settle <= Config.walk.time, "turns after the walk")
		assert(Config.walk.time < Config.hitTime, "still walking at the blow")
	end,
	["the clips have caught up before the blade is pulled out"] = function()
		local caughtUp = Config.hitTime + ImpactShape.holdTime(Config.impact) + Config.catchUp
		assert(caughtUp < Config.pullTime, "still catching up at the pull")
	end,
}
