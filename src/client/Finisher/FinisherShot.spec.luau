--!strict
local FinisherShot = require("./FinisherShot")

local SETTINGS = { side = 7, back = 4, height = 2, focus = 0.5, focusHeight = 1, push = 0.5 }

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end

-- Facing -Z from the origin at an enemy 4 away
local function shot(side: number, progress: number): FinisherShot.Shot
	return FinisherShot.at(0, 0, 0, 0, -1, 4, side, progress, SETTINGS)
end

return {
	["behind and to the chosen side"] = function()
		local right, left = shot(1, 0), shot(-1, 0)
		assert(near(right.x, 7) and near(right.z, 2) and near(right.y, 3), "wrong")
		assert(near(left.x, -7) and near(left.z, right.z), "wrong")
	end,
	["it looks at the focus"] = function()
		local view = shot(1, 0)
		local flat = math.cos(view.pitch)
		local lx, ly, lz = -math.sin(view.yaw) * flat, math.sin(view.pitch), -math.cos(view.yaw) * flat
		local dx, dy, dz = 0 - view.x, 1 - view.y, -2 - view.z
		local length = math.sqrt(dx * dx + dy * dy + dz * dz)
		assert(near(lx, dx / length) and near(ly, dy / length) and near(lz, dz / length), "wrong")
	end,
	["it moves in over time, no further than the push"] = function()
		assert(near(shot(1, 1).x, 3.5), "wrong")
		assert(near(shot(1, 5).x, 3.5), "wrong")
	end,
	["the camera swings forward for the wipe and not before"] = function()
		local settings = { back = 4, wipeBack = -4, swingAt = 2, swingTime = 1 }
		assert(FinisherShot.back(0, settings) == 4, "moved early")
		assert(FinisherShot.back(2.5, settings) == 0, "wrong halfway")
		assert(FinisherShot.back(9, settings) == -4, "wrong at the end")
	end,
}
