--!strict
local CameraMath = require("./CameraMath")

local function assertNear(actual: number, expected: number, name: string)
	assert(math.abs(actual - expected) < 0.01, `{name}: expected {expected}, got {actual}`)
end

local function assertOffset(pitch: number, yaw: number, distance: number, x: number, y: number, z: number)
	local actualX, actualY, actualZ = CameraMath.offset(pitch, yaw, distance)
	assertNear(actualX, x, "x")
	assertNear(actualY, y, "y")
	assertNear(actualZ, z, "z")
end

return {
	["offset: level camera at yaw 0 sits on +Z"] = function()
		assertOffset(0, 0, 10, 0, 0, 10)
	end,
	["offset: pitch 90 is straight above"] = function()
		assertOffset(90, 0, 10, 0, 10, 0)
	end,
	["offset: yaw 90 sits on +X"] = function()
		assertOffset(0, 90, 10, 10, 0, 0)
	end,
	["offset: starting config values"] = function()
		assertOffset(55, 0, 45, 0, 36.862, 25.811)
	end,
	["offset: pitch and yaw combine"] = function()
		assertOffset(30, 180, 20, 0, 10, -17.321)
	end,
	["zoom: wheel up moves closer"] = function()
		assertNear(CameraMath.zoom(45, 1, 4, 25, 65), 41, "distance")
	end,
	["zoom: wheel down moves away"] = function()
		assertNear(CameraMath.zoom(45, -1, 4, 25, 65), 49, "distance")
	end,
	["zoom: stops at the minimum"] = function()
		assertNear(CameraMath.zoom(27, 1, 4, 25, 65), 25, "distance")
	end,
	["zoom: stops at the maximum"] = function()
		assertNear(CameraMath.zoom(63, -1, 4, 25, 65), 65, "distance")
	end,
}
