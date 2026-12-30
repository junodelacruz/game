--!strict
local AimMath = require("./AimMath")

local function expect(yaw: number, x: number, z: number)
	local gotX, gotZ = AimMath.forward(yaw)
	assert(math.abs(gotX - x) < 1e-6 and math.abs(gotZ - z) < 1e-6, `yaw {yaw}: got {gotX}, {gotZ}`)
end

return {
	["yaw 0 looks along -Z"] = function()
		expect(0, 0, -1)
	end,
	["turns the same way as movement"] = function()
		expect(90, -1, 0)
		expect(180, 0, 1)
		expect(-90, 1, 0)
	end,
}
