--!strict
local EnemyRegistry = require("../../shared/Enemy/EnemyRegistry")
local SwingTiming = require("./SwingTiming")

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-9
end

return {
	["a swing at normal speed is not changed"] = function()
		for time = 0, 1, 0.01 do
			assert(near(SwingTiming.clipTime(time, 0.1, 1), time), `changed at {time}`)
		end
	end,
	["a slow swing reaches the hit later"] = function()
		assert(near(SwingTiming.clipTime(0.1, 0.1, 0.5), 0.05), "not half way")
		assert(near(SwingTiming.clipTime(0.2, 0.1, 0.5), 0.1), "not at the hit")
	end,
	["after the hit it goes on at normal speed"] = function()
		assert(near(SwingTiming.clipTime(0.3, 0.1, 0.5), 0.2), "still slow")
		assert(near(SwingTiming.clipTime(0.25, 0.1, 2), 0.3), "still fast")
	end,
	["every enemy's clip hits when its wind-up ends"] = function()
		for _, definition in EnemyRegistry.definitions do
			local windUp, hitTime = definition.attack.windUp, definition.animations.attack.hitTime
			local speed = SwingTiming.speedToHit(hitTime, windUp)
			assert(near(SwingTiming.clipTime(windUp, hitTime, speed), hitTime), definition.id)
		end
	end,
}
