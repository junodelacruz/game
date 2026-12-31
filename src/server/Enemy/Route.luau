--!strict
-- Following a path to its end, and measuring along the ground. Plain numbers only.

local Route = {}

export type Waypoint = { x: number, y: number, z: number }

-- How far away something is on the ground. A height difference counts only when it is more than heightTolerance: then
-- it is on another floor, not on uneven ground.
function Route.distance(dx: number, dy: number, dz: number, heightTolerance: number): number
	local height = if math.abs(dy) > heightTolerance then dy else 0
	return math.sqrt(dx * dx + height * height + dz * dz)
end

-- The waypoint to walk to now, skipping the reached ones. nil once the last one is reached. y is the feet's height.
function Route.advance(
	waypoints: { Waypoint },
	index: number,
	x: number,
	y: number,
	z: number,
	radius: number,
	heightTolerance: number
): number?
	for i = index, #waypoints do
		local waypoint = waypoints[i]
		if Route.distance(waypoint.x - x, waypoint.y - y, waypoint.z - z, heightTolerance) > radius then
			return i
		end
	end
	return nil
end

-- How far along a straight line to look for ground: every spacing studs, up to ahead and not past its end
function Route.groundChecks(distance: number, ahead: number, spacing: number): { number }
	local checks = {}
	for along = spacing, math.min(distance, ahead), spacing do
		table.insert(checks, along)
	end
	return checks
end

return Route
