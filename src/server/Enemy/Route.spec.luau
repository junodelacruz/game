--!strict
local Route = require("./Route")

local WAYPOINTS = { { x = 0, y = 0, z = 0 }, { x = 4, y = 0, z = 0 }, { x = 8, y = 0, z = 0 } }

local function advance(index: number, x: number, y: number): number?
	return Route.advance(WAYPOINTS, index, x, y, 0, 2, 4)
end

return {
	["distance: ignores uneven ground, not another floor"] = function()
		assert(Route.distance(3, 4, 4, 4) == 5, "at the tolerance")
		assert(Route.distance(0, -5, 0, 4) == 5, "past the tolerance")
	end,
	["advance: stays until a waypoint is reached, then skips on"] = function()
		assert(advance(2, 1.9, 0) == 2, "not there yet")
		assert(advance(2, 2, 0) == 3, "at the radius")
		assert(advance(1, 2, 0) == 3, "past two at once")
	end,
	["advance: never goes back"] = function()
		assert(advance(3, 0, 0) == 3, "expected the same waypoint")
	end,
	["advance: a waypoint on another floor is not reached"] = function()
		assert(advance(2, 4, 5) == 2, "expected it to be out of reach")
	end,
	["advance: ends after the last one"] = function()
		assert(advance(3, 7, 0) == nil, "expected the end")
		assert(Route.advance({}, 1, 0, 0, 0, 2, 4) == nil, "no waypoints")
	end,
	["groundChecks: up to the end or the look-ahead"] = function()
		assert(table.concat(Route.groundChecks(100, 6, 2), " ") == "2 4 6", "look-ahead")
		assert(table.concat(Route.groundChecks(5, 12, 2), " ") == "2 4", "end")
		assert(#Route.groundChecks(1, 12, 2) == 0, "already there")
	end,
}
