--!strict
-- Which hit reaction a blow gets. Plain numbers only.

local ReactionRules = {}

export type Direction = "front" | "left" | "right"
export type Reaction = Direction | "stagger"

-- The side a blow comes from, for somebody facing lookX, lookZ (flat, one long) with the attacker toX, toZ away.
-- There is no clip for a blow from behind, so it takes the side it is nearer to.
function ReactionRules.direction(
	lookX: number,
	lookZ: number,
	toX: number,
	toZ: number,
	frontHalfAngle: number
): Direction
	local forward = lookX * toX + lookZ * toZ
	-- Looking along -Z, +X is to the right
	local side = lookX * toZ - lookZ * toX
	if forward >= math.sqrt(toX * toX + toZ * toZ) * math.cos(math.rad(frontHalfAngle)) then
		return "front"
	end
	return if side < 0 then "left" else "right"
end

-- The reaction of an enemy that lost health, or nil. A stun shows the stagger, a flinch the side the blow came from.
function ReactionRules.enemy(stunned: boolean, flinched: boolean, direction: Direction): Reaction?
	if stunned then
		return "stagger"
	end
	return if flinched then direction else nil
end

return ReactionRules
