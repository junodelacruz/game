--!strict
local AimMath = require("./AimMath")

local function expectYaw(x: number, z: number, yaw: number)
	local got = AimMath.yawOf(x, z)
	assert(math.abs((got - yaw + 180) % 360 - 180) < 1e-6, `({x}, {z}): got {got}`)
end

return {
	["yaw 0 looks along -Z"] = function()
		expectYaw(0, -1, 0)
	end,
	["turns the same way as the camera"] = function()
		expectYaw(-1, 0, 90)
		expectYaw(0, 1, 180)
		expectYaw(1, 0, -90)
	end,
	["a tilted direction is made one long"] = function()
		local x, z = AimMath.horizontal(0, -0.5)
		assert(x == 0 and z == -1, `got {x}, {z}`)
	end,
	["straight up has no direction"] = function()
		assert(AimMath.horizontal(0, 0) == nil, "expected nil")
	end,
}
