--!strict
local SurfaceLogic = require("./SurfaceLogic")

local MAX_SLOPE = 60

local function normalY(slope: number): number
	return math.cos(math.rad(slope))
end

local function expect<T>(actual: T, expected: T, name: string)
	assert(actual == expected, `{name}: expected {tostring(expected)}, got {tostring(actual)}`)
end

return {
	["isWalkable: flat floor"] = function()
		expect(SurfaceLogic.isWalkable(1, MAX_SLOPE), true, "floor")
	end,
	["isWalkable: ramps up to the limit"] = function()
		expect(SurfaceLogic.isWalkable(normalY(30), MAX_SLOPE), true, "30 degrees")
		expect(SurfaceLogic.isWalkable(normalY(59), MAX_SLOPE), true, "59 degrees")
		expect(SurfaceLogic.isWalkable(normalY(61), MAX_SLOPE), false, "61 degrees")
	end,
	["isWalkable: not a wall"] = function()
		expect(SurfaceLogic.isWalkable(0, MAX_SLOPE), false, "wall")
	end,
	["isWalkable: not a ceiling"] = function()
		expect(SurfaceLogic.isWalkable(-1, MAX_SLOPE), false, "ceiling")
	end,
}
