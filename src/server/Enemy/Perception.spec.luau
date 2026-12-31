--!strict
local Perception = require("./Perception")

local SIGHT = { range = 35, halfAngle = 60, closeRange = 10 }

-- The enemy faces -Z
local function needsRay(dx: number, dy: number, dz: number): boolean
	return Perception.needsRay(dx, dy, dz, 0, -1, SIGHT)
end

local function atAngle(degrees: number, distance: number): boolean
	local angle = math.rad(degrees)
	return needsRay(distance * math.sin(angle), 0, -distance * math.cos(angle))
end

return {
	["cone: up to and including the range"] = function()
		assert(needsRay(0, 0, -35), "at the range")
		assert(not needsRay(0, 0, -35.01), "past the range")
	end,
	["cone: up to and including the half angle, on both sides"] = function()
		for _, side in { -1, 1 } do
			assert(atAngle(side * 60, 20), "at the edge")
			assert(not atAngle(side * 60.1, 20), "outside the edge")
		end
	end,
	["cone: height counts towards the distance"] = function()
		assert(needsRay(0, 21, -28), "35 studs away")
		assert(not needsRay(0, 22, -28), "more than 35 studs away")
	end,
	["cone: follows the facing"] = function()
		assert(Perception.needsRay(20, 0, 0, 1, 0, SIGHT), "ahead")
		assert(not Perception.needsRay(0, 0, -20, 1, 0, SIGHT), "to the side")
	end,
	["close: on every side, up to and including the radius"] = function()
		assert(needsRay(0, 0, 10), "at the radius, behind")
		assert(not needsRay(0, 0, 10.01), "past the radius, behind")
		assert(not needsRay(0, 8, 8), "height counts too")
		assert(needsRay(0, 0, 0), "on the same spot")
	end,
	["notices: only with line of sight, close by too"] = function()
		for _, dz in { -20, 5 } do
			for _, clear in { true, false } do
				local noticed = Perception.notices(0, 0, dz, 0, -1, SIGHT, function()
					return clear
				end)
				assert(noticed == clear, `at {dz} with a clear line {clear}`)
			end
		end
	end,
	["notices: does not ask for line of sight when it cannot matter"] = function()
		local noticed = Perception.notices(0, 0, 20, 0, -1, SIGHT, function()
			error("no ray needed")
		end)
		assert(not noticed, "out of view")
	end,
}
