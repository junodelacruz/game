--!strict
-- Pure route decisions: waypoint progression and when to plan a path again.
-- Plain values only, so it runs under Lune as well as Roblox.

local PathLogic = {}

export type Waypoint = {
	x: number,
	y: number, -- ground height
	z: number,
}

export type Settings = {
	arriveRadius: number,
	waypointRadius: number,
	waypointHeight: number,
	holdInterval: number,
	holdMinChange: number,
	holdPathInterval: number,
}

local function groundDistance(x1: number, z1: number, x2: number, z2: number): number
	return math.sqrt((x2 - x1) ^ 2 + (z2 - z1) ^ 2)
end

-- Height matters too: standing under a ledge is not reaching the waypoint on top of it
function PathLogic.reached(waypoint: Waypoint, x: number, feetY: number, z: number, settings: Settings): boolean
	return groundDistance(x, z, waypoint.x, waypoint.z) <= settings.waypointRadius
		and math.abs(waypoint.y - feetY) <= settings.waypointHeight
end

-- The waypoint to walk to now. Never goes past the last one, which is the destination.
function PathLogic.advance(
	route: { Waypoint },
	index: number,
	x: number,
	feetY: number,
	z: number,
	settings: Settings
): number
	while index < #route and PathLogic.reached(route[index], x, feetY, z, settings) do
		index += 1
	end
	return index
end

-- Studs left to walk along the route, over the ground, heading for route[index] from (x, z)
function PathLogic.remaining(route: { Waypoint }, index: number, x: number, z: number): number
	local total = 0
	for i = index, #route do
		local waypoint = route[i]
		total += groundDistance(x, z, waypoint.x, waypoint.z)
		x, z = waypoint.x, waypoint.z
	end
	return total
end

-- While right click is held: is the point under the mouse worth a new destination?
function PathLogic.worthRetargeting(
	goalX: number?,
	goalZ: number?,
	x: number,
	z: number,
	distanceFromCharacter: number,
	sinceLastCheck: number,
	settings: Settings
): boolean
	-- Holding the mouse on your own feet would otherwise restart the walk every frame
	if distanceFromCharacter <= settings.arriveRadius or sinceLastCheck < settings.holdInterval then
		return false
	end
	if not goalX or not goalZ then
		return true
	end
	return groundDistance(goalX, goalZ, x, z) >= settings.holdMinChange
end

-- Path requests while held are limited. Waiting for the pending one stops
-- a slow computation from being replaced before it can ever finish.
function PathLogic.mayPlanWhileHeld(pending: boolean, sinceLastPlan: number, settings: Settings): boolean
	return not pending and sinceLastPlan >= settings.holdPathInterval
end

-- A result is only used if nothing has been requested or cancelled since
function PathLogic.isCurrent(request: number, latest: number): boolean
	return request == latest
end

-- A blockage behind the character does not matter
function PathLogic.blocksRoute(blockedIndex: number, currentIndex: number): boolean
	return blockedIndex >= currentIndex
end

function PathLogic.canRetry(retries: number, maxRetries: number): boolean
	return retries < maxRetries
end

-- Can the character walk from one ground height to the next without jumping or falling?
function PathLogic.canStep(fromY: number, toY: number, maxStep: number): boolean
	return math.abs(toY - fromY) <= maxStep
end

-- How many pieces to split a straight line into, so none is longer than the spacing
function PathLogic.sampleCount(distance: number, spacing: number): number
	return math.max(1, math.ceil(distance / spacing))
end

-- Can the whole route be walked from these feet, never stepping up or down more than maxStep?
-- groundAt returns the ground height at x, z close to nearY, or nil if there is none.
function PathLogic.isWalkableRoute(
	start: Waypoint,
	route: { Waypoint },
	groundAt: (x: number, z: number, nearY: number) -> number?,
	spacing: number,
	maxStep: number
): boolean
	local from = start
	local height = start.y
	for _, to in route do
		local count = PathLogic.sampleCount(groundDistance(from.x, from.z, to.x, to.z), spacing)
		for i = 1, count do
			local x = from.x + (to.x - from.x) * i / count
			local z = from.z + (to.z - from.z) * i / count
			local ground = groundAt(x, z, height)
			if not ground or not PathLogic.canStep(height, ground, maxStep) then
				return false
			end
			height = ground
		end
		from = to
	end
	return true
end

return PathLogic
