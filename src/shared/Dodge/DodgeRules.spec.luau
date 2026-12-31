--!strict
local DodgeConfig = require("../Config/Dodge")
local DodgeRules = require("./DodgeRules")

return {
	["the first roll may start"] = function()
		assert(DodgeRules.canStart(nil, 10, 1, 0), "expected a roll")
	end,
	["waits for the cooldown"] = function()
		assert(not DodgeRules.canStart(10, 10.8, 1, 0.1), "too soon")
		assert(DodgeRules.canStart(10, 10.95, 1, 0.1), "within the slack")
	end,
	["is within a window only after a roll and before it ends"] = function()
		assert(not DodgeRules.isWithin(nil, 10, 0.35), "no roll")
		assert(DodgeRules.isWithin(10, 10.2, 0.35), "inside")
		assert(not DodgeRules.isWithin(10, 10.4, 0.35), "over")
	end,
	["slows down but covers the distance"] = function()
		local distance, duration, startSpeed = 12, 0.5, 1.5
		local first = DodgeRules.speed(0, distance, duration, startSpeed)
		local last = DodgeRules.speed(duration, distance, duration, startSpeed)
		assert(first > last and last > 0, "expected it to slow down without stopping")
		local travelled, steps = 0, 100
		for index = 1, steps do
			local elapsed = (index - 0.5) * duration / steps
			travelled += DodgeRules.speed(elapsed, distance, duration, startSpeed) * duration / steps
		end
		assert(math.abs(travelled - distance) < 0.001, `travelled {travelled}`)
	end,
	["the config makes sense"] = function()
		assert(DodgeConfig.invulnerableTime <= DodgeConfig.duration, "protection outlasts the roll")
		assert(DodgeConfig.duration <= DodgeConfig.cooldown, "rolls would overlap")
		assert(DodgeConfig.startSpeed >= 1 and DodgeConfig.startSpeed < 2, "the roll must slow down, not stop")
	end,
}
