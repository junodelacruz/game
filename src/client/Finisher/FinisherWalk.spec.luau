--!strict
local FinisherWalk = require("./FinisherWalk")
local Config = require("../../shared/Config/Finisher")

local SETTINGS = { distance = 3, time = 1, settle = 0.2 }

return {
	["the walk starts at its full length and ends on the spot"] = function()
		assert(FinisherWalk.remaining(0, 3, SETTINGS) == 3, "wrong at the start")
		assert(FinisherWalk.remaining(0.5, 3, SETTINGS) == 1.5, "wrong halfway")
		assert(FinisherWalk.remaining(1, 3, SETTINGS) == 0, "wrong at the end")
		assert(FinisherWalk.remaining(5, 3, SETTINGS) == 0, "wrong afterwards")
	end,
	["a walk with no room stays on the spot"] = function()
		assert(FinisherWalk.remaining(0.5, 0, SETTINGS) == 0, "moved")
	end,
	["the attacker gets onto the line over the settle time"] = function()
		assert(FinisherWalk.settled(0, SETTINGS) == 0, "jumped")
		assert(FinisherWalk.settled(0.2, SETTINGS) == 1, "late")
	end,
	["the configured walk is over before the blow"] = function()
		assert(Config.walk.settle <= Config.walk.time, "settles after the walk")
		assert(Config.walk.time < Config.hitTime, "still walking at the blow")
	end,
}
