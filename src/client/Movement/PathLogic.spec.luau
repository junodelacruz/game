--!strict
local PathLogic = require("./PathLogic")

local settings: PathLogic.Settings = {
	arriveRadius = 2,
	waypointRadius = 2,
	waypointHeight = 4,
	holdInterval = 0.1,
	holdMinChange = 1,
	holdPathInterval = 0.25,
}

local function expect<T>(actual: T, expected: T, name: string)
	assert(actual == expected, `{name}: expected {tostring(expected)}, got {tostring(actual)}`)
end

local function at(x: number, y: number): PathLogic.Waypoint
	return { x = x, y = y, z = 0 }
end

local route = { at(0, 0), at(4, 0), at(8, 0), at(12, 0) }

-- A floor at height 0, a platform 8 studs high from x = 10, and a ramp up to it where z >= 10
local function world(x: number, z: number, nearY: number): number?
	local height = 0
	if x >= 10 then
		height = 8
	elseif z >= 10 then
		height = math.clamp(x - 2, 0, 8)
	end
	-- Like the raycast: ground further than a step from nearY is not found
	return if math.abs(height - nearY) <= 2.5 then height else nil
end

local function walkable(start: PathLogic.Waypoint, waypoints: { PathLogic.Waypoint }): boolean
	return PathLogic.isWalkableRoute(start, waypoints, world, 2, 2)
end

local function point(x: number, y: number, z: number): PathLogic.Waypoint
	return { x = x, y = y, z = z }
end

return {
	["reached: close on the ground and in height"] = function()
		expect(PathLogic.reached(at(4, 0), 3, 0, 0, settings), true, "reached")
	end,
	["reached: not from too far away"] = function()
		expect(PathLogic.reached(at(4, 0), 1, 0, 0, settings), false, "reached")
	end,
	["reached: not from underneath a ledge"] = function()
		expect(PathLogic.reached(at(4, 6), 4, 0, 0, settings), false, "reached")
	end,
	["advance: moves to the next waypoint"] = function()
		expect(PathLogic.advance(route, 2, 4, 0, 0, settings), 3, "index")
	end,
	["advance: stays when not there yet"] = function()
		expect(PathLogic.advance(route, 3, 4, 0, 0, settings), 3, "index")
	end,
	["advance: skips several waypoints already reached"] = function()
		local close = { at(1, 0), at(2, 0), at(9, 0) }
		expect(PathLogic.advance(close, 1, 1.5, 0, 0, settings), 3, "index")
	end,
	["advance: never goes past the last waypoint"] = function()
		expect(PathLogic.advance(route, 4, 12, 0, 0, settings), 4, "index")
	end,
	["retarget: starts when there is no destination"] = function()
		expect(PathLogic.worthRetargeting(nil, nil, 10, 0, 10, 1, settings), true, "retarget")
	end,
	["retarget: ignores the mouse on your own feet"] = function()
		expect(PathLogic.worthRetargeting(nil, nil, 1, 0, 1, 1, settings), false, "retarget")
	end,
	["retarget: waits for the hold interval"] = function()
		expect(PathLogic.worthRetargeting(0, 0, 10, 0, 20, 0.05, settings), false, "too soon")
		expect(PathLogic.worthRetargeting(0, 0, 10, 0, 20, 0.2, settings), true, "later")
	end,
	["retarget: ignores tiny mouse movement"] = function()
		expect(PathLogic.worthRetargeting(0, 0, 0.5, 0, 20, 1, settings), false, "retarget")
	end,
	["hold: limits how often paths are planned"] = function()
		expect(PathLogic.mayPlanWhileHeld(false, 0.1, settings), false, "too soon")
		expect(PathLogic.mayPlanWhileHeld(false, 0.3, settings), true, "later")
	end,
	["hold: waits for the pending path"] = function()
		expect(PathLogic.mayPlanWhileHeld(true, 10, settings), false, "pending")
	end,
	["results: older requests are ignored"] = function()
		expect(PathLogic.isCurrent(1, 2), false, "older")
		expect(PathLogic.isCurrent(2, 2), true, "latest")
	end,
	["blocked: only ahead of the character"] = function()
		expect(PathLogic.blocksRoute(2, 3), false, "behind")
		expect(PathLogic.blocksRoute(3, 3), true, "current")
		expect(PathLogic.blocksRoute(5, 3), true, "ahead")
	end,
	["retries: stop at the limit"] = function()
		expect(PathLogic.canRetry(2, 3), true, "under")
		expect(PathLogic.canRetry(3, 3), false, "at")
	end,
	["step: small rises and drops are walkable"] = function()
		expect(PathLogic.canStep(0, 2, 2), true, "up")
		expect(PathLogic.canStep(2, 0, 2), true, "down")
		expect(PathLogic.canStep(0, 3, 2), false, "ledge")
		expect(PathLogic.canStep(10, 0, 2), false, "drop")
	end,
	["route: up the ramp is walkable"] = function()
		local up = { point(0, 0, 12), point(12, 8, 12), point(14, 8, 0) }
		expect(walkable(point(0, 0, 0), up), true, "walkable")
	end,
	["route: down the ramp is walkable"] = function()
		local down = { point(12, 8, 12), point(0, 0, 12), point(0, 0, 0) }
		expect(walkable(point(14, 8, 0), down), true, "walkable")
	end,
	["route: cannot drop off the platform"] = function()
		expect(walkable(point(14, 8, 0), { point(0, 0, 0) }), false, "walkable")
	end,
	["route: cannot climb the platform without the ramp"] = function()
		expect(walkable(point(0, 0, 0), { point(14, 8, 0) }), false, "walkable")
	end,
	["samples: no piece is longer than the spacing"] = function()
		expect(PathLogic.sampleCount(10, 2), 5, "exact")
		expect(PathLogic.sampleCount(11, 2), 6, "rounds up")
		expect(PathLogic.sampleCount(0, 2), 1, "at least one")
	end,
	["remaining: the distance along the route"] = function()
		local path = { at(3, 0), { x = 3, y = 0, z = 4 } }
		expect(PathLogic.remaining(path, 1, 0, 0), 7, "from the start")
		expect(PathLogic.remaining(path, 2, 3, 1), 3, "on the last leg")
	end,
}
