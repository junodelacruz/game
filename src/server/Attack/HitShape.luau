--!strict
-- Is a target inside an attack? A flat arc in front of the attacker. Plain numbers only.

local HitShape = {}

export type Shape = { range: number, halfAngle: number, maxHeight: number }

-- dx, dy, dz go from the attacker to the target. forwardX and forwardZ are the aim, one long.
function HitShape.contains(
	dx: number,
	dy: number,
	dz: number,
	forwardX: number,
	forwardZ: number,
	shape: Shape
): boolean
	if math.abs(dy) > shape.maxHeight then
		return false
	end
	local distance = math.sqrt(dx * dx + dz * dz)
	if distance > shape.range then
		return false
	end
	if distance == 0 then
		return true
	end
	local cosine = (dx * forwardX + dz * forwardZ) / distance
	-- The small margin keeps a target exactly on the edge inside, despite rounding
	return cosine >= math.cos(math.rad(shape.halfAngle)) - 1e-6
end

return HitShape
