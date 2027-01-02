--!strict
local GrassSway = require("./GrassSway")

local settings = {
	windDirection = { x = 2, z = 0 },
	swayAngle = 10,
	leanAngle = 5,
	speed = 1,
	waveLength = 20,
	pushRadius = 4,
	pushAngle = 40,
}

local function near(a: number, b: number)
	assert(math.abs(a - b) < 1e-6, `expected {b}, got {a}`)
end

return {
	["leans downwind only along the wind"] = function()
		local x, z = GrassSway.tilt(settings, 0, 0, 0)
		near(x, math.rad(5))
		near(z, 0)
	end,

	["stays between the lean minus and plus the sway"] = function()
		for time = 0, 20 do
			local x = GrassSway.tilt(settings, 3, 7, time / 2)
			assert(x >= math.rad(-5) - 1e-6 and x <= math.rad(15) + 1e-6, `tilt {x}`)
		end
	end,

	["repeats every wave length downwind"] = function()
		near(GrassSway.tilt(settings, 1, 0, 3), GrassSway.tilt(settings, 21, 0, 3))
	end,

	["bends away from the player"] = function()
		local plainX, plainZ = GrassSway.tilt(settings, 0, 2, 0)
		local x, z = GrassSway.tilt(settings, 0, 2, 0, 0, 0)
		near(x, plainX)
		near(z, plainZ + math.rad(20))
	end,

	["ignores a player out of reach or exactly on the clump"] = function()
		local plainX = GrassSway.tilt(settings, 10, 0, 0)
		near(GrassSway.tilt(settings, 10, 0, 0, 0, 0), plainX)
		near(GrassSway.tilt(settings, 10, 0, 0, 10, 0), plainX)
	end,
}
