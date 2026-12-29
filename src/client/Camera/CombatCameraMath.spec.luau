--!strict
local CombatCameraMath = require("./CombatCameraMath")

local function assertNear(actual: number, expected: number, name: string)
	assert(math.abs(actual - expected) < 0.01, `{name}: expected {expected}, got {actual}`)
end

local function look(yaw: number, pitch: number, x: number, y: number): (number, number)
	return CombatCameraMath.look(yaw, pitch, x, y, 0.5, -20, 60)
end

return {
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
	["shoulder is to the camera's right"] = function()
		local x, z = CombatCameraMath.shoulder(0, 2)
		assertNear(x, 2, "x at yaw 0")
		assertNear(z, 0, "z at yaw 0")
		x, z = CombatCameraMath.shoulder(90, 2)
		assertNear(x, 0, "x at yaw 90")
		assertNear(z, -2, "z at yaw 90")
	end,
}
