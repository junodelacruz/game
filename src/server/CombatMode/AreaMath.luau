--!strict
-- Geometry for combat areas. Plain numbers only, so it can be tested without Roblox.

local AreaMath = {}

-- Is a point inside a box? x, y and z are measured from the box's centre along its own axes,
-- so a rotated box needs no extra work here. The faces count as inside.
function AreaMath.contains(x: number, y: number, z: number, sizeX: number, sizeY: number, sizeZ: number): boolean
	return math.abs(x) <= sizeX / 2 and math.abs(y) <= sizeY / 2 and math.abs(z) <= sizeZ / 2
end

return AreaMath
