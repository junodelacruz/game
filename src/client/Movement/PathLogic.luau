--!strict
-- Pure route decisions: waypoint progression and when to plan a path again.
-- Plain values only, so it runs under Lune as well as Roblox.

local PathLogic = {}

export type Waypoint = {
	x: number,
	y: number, -- ground height
	z: number,
	jump: boolean, -- jump on the way to this waypoint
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

return PathLogic
