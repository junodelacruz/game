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
	["a press counts from the time the client claims, up to the cap"] = function()
		local age = DodgeRules.pressAge(9.95, 10, 0.15)
		assert(age and math.abs(age - 0.05) < 1e-9, `age {age}`)
		assert(DodgeRules.pressAge(9, 10, 0.15) == 0.15, "older than the cap")
		assert(DodgeRules.pressAge(11, 10, 0.15) == 0, "from the future")
	end,
	["a claimed press time that is not a finite number is refused"] = function()
		for _, claimed in { "10", true, {}, 0 / 0, math.huge, -math.huge } :: { unknown } do
			assert(DodgeRules.pressAge(claimed, 10, 0.15) == nil, `accepted {claimed}`)
		end
		assert(DodgeRules.pressAge(nil, 10, 0.15) == nil, "accepted nothing")
	end,
	["a roll covers a hit only from its start, for the window"] = function()
		assert(not DodgeRules.covers(nil, 10, 0.35), "no roll")
		assert(DodgeRules.covers(10, 10, 0.35), "pressed as it landed")
		assert(DodgeRules.covers(10, 10.34, 0.35), "inside")
		assert(not DodgeRules.covers(10, 10.36, 0.35), "over")
		assert(not DodgeRules.covers(10.01, 10, 0.35), "pressed after the blade")
	end,
	["a late dodge saves only if its press was before the hit and within the cap"] = function()
		local cap, window, hitAt = DodgeConfig.lateWait, DodgeConfig.invulnerableTime, 100
		local function saved(pressed: number, arrived: number): boolean
			local age = assert(DodgeRules.pressAge(pressed, arrived, cap))
			return DodgeRules.covers(arrived - age, hitAt, window)
		end
		assert(saved(99.95, 100.1), "pressed before, arrived in time")
		assert(not saved(100.05, 100.1), "pressed after the blade")
		assert(not saved(99.95, 100.2), "arrived too late for the cap to reach the hit")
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
	["config: a roll still on screen when the blade lands is safe (issue #163)"] = function()
		assert(DodgeConfig.invulnerableTime >= DodgeConfig.duration, "the end of the roll can be hit")
	end,
	["the config makes sense"] = function()
		assert(DodgeConfig.invulnerableTime <= DodgeConfig.duration, "protection outlasts the roll")
		assert(DodgeConfig.lateWait >= 0 and DodgeConfig.lateWait <= 0.15, "the cap was decided as 0.15 s at most")
		assert(DodgeConfig.duration <= DodgeConfig.cooldown, "rolls would overlap")
		assert(DodgeConfig.startSpeed >= 1 and DodgeConfig.startSpeed < 2, "the roll must slow down, not stop")
	end,
}
