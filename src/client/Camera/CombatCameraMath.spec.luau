--!strict
local CombatCameraMath = require("./CombatCameraMath")

local function assertNear(actual: number, expected: number, name: string)
	assert(math.abs(actual - expected) < 0.01, `{name}: expected {expected}, got {actual}`)
end

local function look(yaw: number, pitch: number, x: number, y: number): (number, number)
	return CombatCameraMath.look(yaw, pitch, x, y, 0.5, -20, 60)
end

return {
	["the view eases to the wanted angle, the short way round, at any frame rate"] = function()
		local once = CombatCameraMath.smooth(0, 90, 0.05, 1 / 30)
		local twice = CombatCameraMath.smooth(CombatCameraMath.smooth(0, 90, 0.05, 1 / 60), 90, 0.05, 1 / 60)
		assert(math.abs(once - twice) < 1e-6, "depends on the frame rate")
		assert(once > 0 and once < 90, "no easing")
		assert(CombatCameraMath.smooth(350, 10, 0.05, 1 / 60) > 350, "went the long way")
		assert(CombatCameraMath.smooth(0, 90, 0, 1 / 60) == 90, "0 is off")
	end,
	["mouse right lowers yaw and wraps"] = function()
		local yaw = look(0, 0, 20, 0)
		assertNear(yaw, 350, "yaw")
	end,
	["mouse down raises the camera"] = function()
		local _, pitch = look(0, 10, 0, 20)
		assertNear(pitch, 20, "pitch")
	end,
	["pitch stays within its limits"] = function()
		local _, high = look(0, 0, 0, 1000)
		local _, low = look(0, 0, 0, -1000)
		assertNear(high, 60, "max")
		assertNear(low, -20, "min")
	end,
	["a wall moves the camera in at once"] = function()
		assertNear(CombatCameraMath.follow(12, 3, 20, 0.1), 3, "distance")
		assertNear(CombatCameraMath.follow(nil, 12, 20, 0.1), 12, "first frame")
	end,
	["it goes back out gradually and no further than allowed"] = function()
		assertNear(CombatCameraMath.follow(3, 12, 20, 0.1), 5, "part way")
		assertNear(CombatCameraMath.follow(11, 12, 20, 0.1), 12, "at the end")
	end,
	["shoulder is to the camera's right"] = function()
		local x, z = CombatCameraMath.shoulder(0, 2)
		assertNear(x, 2, "x at yaw 0")
		assertNear(z, 0, "z at yaw 0")
		x, z = CombatCameraMath.shoulder(90, 2)
		assertNear(x, 0, "x at yaw 90")
		assertNear(z, -2, "z at yaw 90")
	end,
}
