--!strict
local ImpactShape = require("./ImpactShape")
local Config = require("../../shared/Config/Finisher")

local SETTINGS = { frames = { { tone = "paper", time = 0.1 }, { tone = "ink", time = 0.2 } }, fade = 0.2 }

return {
	["each tone holds in turn, then the last one fades"] = function()
		assert(ImpactShape.at(0, SETTINGS) == "paper", "wrong")
		assert(ImpactShape.at(0.15, SETTINGS) == "ink", "wrong")
		local tone, strength = ImpactShape.at(0.4, SETTINGS)
		assert(tone == "ink" and strength > 0 and strength < 1, "wrong")
		assert(ImpactShape.at(0.55, SETTINGS) == nil, "wrong")
		assert(ImpactShape.at(-0.1, SETTINGS) == nil, "wrong")
	end,
	-- The limit for flashing content is three flashes in a second; each change of tone is at most half of one
	["the configured frames do not flash"] = function()
		assert(#Config.impact.frames <= 3, "too many changes of tone")
		for _, frame in Config.impact.frames do
			assert(frame.time >= 0.1, `a {frame.tone} frame is too short`)
		end
	end,
	["the blow is shown before the enemy falls apart"] = function()
		local shown = Config.hitTime + ImpactShape.holdTime(Config.impact)
		assert(shown < Config.pullTime and Config.pullTime < Config.defeatTime, "wrong")
		assert(Config.defeatTime <= Config.duration, "wrong")
	end,
}
