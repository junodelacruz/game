--!strict
local DuelMath = require("./DuelMath")

local ROLL = { distance = 12, duration = 0.5, startSpeed = 1.5 }
local STEP = { distance = 2, from = 0.1, to = 0.3 }

return {
	["a roll covers its distance and then stops"] = function()
		local moved = 0
		for i = 0, 499 do
			moved += assert(DuelMath.rollSpeed((i + 0.5) / 1000, ROLL)) / 1000
		end
		assert(math.abs(moved - 12) < 0.01, `moved {moved}`)
		assert(DuelMath.rollSpeed(0.5, ROLL) == nil and DuelMath.rollSpeed(-0.1, ROLL) == nil, "over")
	end,
	["a step starts late and ends at its distance"] = function()
		assert(DuelMath.stepped(0.1, STEP) == 0, "not begun")
		assert(math.abs(DuelMath.stepped(0.2, STEP) - 1) < 1e-6, "halfway")
		assert(DuelMath.stepped(5, STEP) == 2, "done")
	end,
	["swings alternate"] = function()
		assert(DuelMath.hitTime(1, 0.3, 0.6) == 0.3 and DuelMath.hitTime(2, 0.3, 0.6) == 0.6, "light, then heavy")
	end,
}
