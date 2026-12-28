--!strict
local SwordIdleLogic = require("./SwordIdleLogic")
local Config = require("../../shared/Config/Animation")

local function plays(drawn: unknown, state: string, speed: number, health: number): boolean
	return SwordIdleLogic.shouldPlay(drawn, state, speed, health, 0.75)
end

return {
	["shouldPlay: standing with the sword drawn"] = function()
		for _, state in { "Running", "RunningNoPhysics", "Landed" } do
			assert(plays(true, state, 0, 100), state)
		end
		assert(plays(true, "Running", 0.75, 100), "at the threshold")
	end,
	["shouldPlay: not with the sword sheathed or missing"] = function()
		assert(not plays(false, "Running", 0, 100), "sheathed")
		assert(not plays(nil, "Running", 0, 100), "no sword")
	end,
	["shouldPlay: not while moving"] = function()
		assert(not plays(true, "Running", 16, 100), "running")
	end,
	["shouldPlay: not in the air, seated or climbing"] = function()
		for _, state in { "Jumping", "Freefall", "Seated", "Climbing", "Swimming", "Dead" } do
			assert(not plays(true, state, 0, 100), state)
		end
	end,
	["shouldPlay: not when dead"] = function()
		assert(not plays(true, "Running", 0, 0), "dead")
	end,
	["config: the sword idle is its own animation"] = function()
		assert(string.match(Config.swordIdle.id, "^rbxassetid://%d+$"), "id")
		assert(Config.swordIdle.id ~= Config.slots.idle, "same as the idle")
	end,
}
