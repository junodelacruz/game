--!strict
-- Does an enemy notice a player? Plain numbers only.
-- dx, dy, dz go from the enemy to the player. facingX and facingZ are where the enemy faces, one long.
local HitShape = require("../Attack/HitShape")

local Perception = {}

export type Sight = { range: number, halfAngle: number, closeRange: number }

-- Would the enemy notice this player if nothing is in between? Cheap, so ask it before casting a ray.
function Perception.needsRay(
	dx: number,
	dy: number,
	dz: number,
	facingX: number,
	facingZ: number,
	sight: Sight
): boolean
	local distance = math.sqrt(dx * dx + dy * dy + dz * dz)
	if distance <= sight.closeRange then
		return true
	end
	-- The cone is flat, so height only counts towards the distance: a player uphill is as visible as one ahead
	local cone = { range = sight.range, halfAngle = sight.halfAngle, maxHeight = sight.range }
	return distance <= sight.range and HitShape.contains(dx, dy, dz, facingX, facingZ, cone)
end

-- hasLineOfSight is only called when its answer matters, so it can cast the ray itself
function Perception.notices(
	dx: number,
	dy: number,
	dz: number,
	facingX: number,
	facingZ: number,
	sight: Sight,
	hasLineOfSight: () -> boolean
): boolean
	return Perception.needsRay(dx, dy, dz, facingX, facingZ, sight) and hasLineOfSight()
end

return Perception
