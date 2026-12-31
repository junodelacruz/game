--!strict
-- When does an enemy need a new path? Computing one is slow, so it happens as rarely as possible. Plain values only.

local PathRules = {}

export type Settings = { minInterval: number, goalTolerance: number }
-- The latest path computation: when it was, and where it led.
-- Keep it while the enemy walks straight, or a way that opens and closes would get around the minInterval.
export type LastPath = { computedAt: number, x: number, y: number, z: number }

-- For an enemy that cannot walk straight to x, y, z.
-- usable is false when the last path is blocked, failed, was walked to its end or was left to walk straight.
function PathRules.needsNew(
	last: LastPath?,
	usable: boolean,
	x: number,
	y: number,
	z: number,
	now: number,
	settings: Settings
): boolean
	if not last then
		return true
	end
	if now < last.computedAt + settings.minInterval then
		return false
	end
	local dx, dy, dz = x - last.x, y - last.y, z - last.z
	return not usable or math.sqrt(dx * dx + dy * dy + dz * dz) > settings.goalTolerance
end

return PathRules
