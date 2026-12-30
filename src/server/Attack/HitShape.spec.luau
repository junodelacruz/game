--!strict
local HitShape = require("./HitShape")

local SHAPE = { range = 7, halfAngle = 60, maxHeight = 4 }

-- The aim is along -Z
local function hits(dx: number, dy: number, dz: number): boolean
	return HitShape.contains(dx, dy, dz, 0, -1, SHAPE)
end

return {
	["hits straight ahead up to the range"] = function()
		assert(hits(0, 0, -1), "close")
		assert(hits(0, 0, -7), "at the range")
		assert(not hits(0, 0, -7.1), "past the range")
	end,
	["misses behind"] = function()
		assert(not hits(0, 0, 3), "behind")
	end,
	["hits up to the half angle on both sides"] = function()
		for _, side in { -1, 1 } do
			local inside, outside = math.rad(59), math.rad(61)
			assert(hits(side * 5 * math.sin(inside), 0, -5 * math.cos(inside)), "inside")
			assert(not hits(side * 5 * math.sin(outside), 0, -5 * math.cos(outside)), "outside")
		end
	end,
	["misses too far above or below"] = function()
		assert(hits(0, 4, -3) and hits(0, -4, -3), "within the height")
		assert(not hits(0, 4.1, -3) and not hits(0, -4.1, -3), "outside the height")
	end,
	["measures range flat, ignoring height"] = function()
		assert(hits(0, 3, -7), "height must not shorten the reach")
	end,
	["hits a target on the same spot"] = function()
		assert(hits(0, 0, 0), "same spot")
	end,
}
