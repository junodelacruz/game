--!strict
-- Pure rule for which surfaces can be walked on. Plain values only, so it runs under Lune as well as Roblox.

local SurfaceLogic = {}

-- normalY is the y of the surface's unit normal: 1 for flat floor, 0 for a wall, negative for a ceiling.
-- maxSlope is in degrees from flat.
function SurfaceLogic.isWalkable(normalY: number, maxSlope: number): boolean
	return normalY >= math.cos(math.rad(maxSlope))
end

return SurfaceLogic
