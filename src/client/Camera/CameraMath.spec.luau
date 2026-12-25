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
	["wrap: leaves angles in range alone"] = function()
		assertNear(CameraMath.wrapYaw(0), 0, "zero")
		assertNear(CameraMath.wrapYaw(359), 359, "below a full turn")
	end,
	["wrap: a full turn is zero"] = function()
		assertNear(CameraMath.wrapYaw(360), 0, "yaw")
	end,
	["rotate: wraps past 360"] = function()
		assertNear(CameraMath.rotate(350, 20), 10, "yaw")
	end,
	["rotate: wraps below zero"] = function()
		assertNear(CameraMath.rotate(10, -20), 350, "yaw")
	end,
	["rotate: handles several turns at once"] = function()
		assertNear(CameraMath.rotate(0, 725), 5, "forward")
		assertNear(CameraMath.rotate(0, -725), 355, "backward")
	end,
	["rotate: wrapped yaw gives the same camera position"] = function()
		local x, y, z = CameraMath.offset(45, 450, 10)
		assertOffset(45, CameraMath.wrapYaw(450), 10, x, y, z)
	end,
	["drag: dragging right lowers yaw"] = function()
		assertNear(CameraMath.dragDelta(100, 0.4), -40, "right")
		assertNear(CameraMath.dragDelta(-100, 0.4), 40, "left")
	end,
	["keys: speed does not depend on frame rate"] = function()
		assertNear(CameraMath.keyDelta(1, 120, 0.5), -60, "one long frame")
		assertNear(CameraMath.keyDelta(1, 120, 1 / 60) * 30, -60, "thirty short frames")
	end,
	["keys: left raises yaw and no key does nothing"] = function()
		assertNear(CameraMath.keyDelta(-1, 120, 0.5), 60, "left")
		assertNear(CameraMath.keyDelta(0, 120, 0.5), 0, "none")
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
