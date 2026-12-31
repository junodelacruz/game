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

function ReactionRules.pick(damage: number, heavyDamage: number, direction: Direction): Reaction
	return if damage >= heavyDamage then "stagger" else direction
end

-- The reaction of an enemy that lost damage health, or nil. It shows a flinch when it flinches. A heavy blow also
-- staggers it to the eye while it cannot be flinched, but not over a swing, whose wind-up must stay readable.
function ReactionRules.enemy(
	damage: number,
	heavyDamage: number,
	flinched: boolean,
	swinging: boolean,
	direction: Direction
): Reaction?
	if flinched then
		return ReactionRules.pick(damage, heavyDamage, direction)
	elseif damage >= heavyDamage and not swinging then
		return "stagger"
	end
	return nil
end

return ReactionRules
