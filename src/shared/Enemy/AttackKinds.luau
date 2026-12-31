--!strict
-- What answers each kind of enemy attack, and which attacks a type uses. Plain values only, used by both sides.

local AttackKinds = {}

-- nil is a normal attack, answered by a dodge, a block or a parry. "unblockable" goes through any guard, so it must be
-- dodged. "undodgeable" catches a roll, so it must be blocked or parried.
export type Kind = "unblockable" | "undodgeable"
export type Outcome = "parry" | "block"
export type Verdict = "dodged" | "parry" | "block" | "wait" | "hit"

function AttackKinds.canDodge(kind: string?): boolean
	return kind ~= "undodgeable"
end

function AttackKinds.canGuard(kind: string?): boolean
	return kind ~= "unblockable"
end

-- What becomes of a hit that is due. invulnerable is whether a roll covered the moment the blade arrived, guard what
-- the guard did to it, and mayStillParry whether a late parry press could still be on its way.
function AttackKinds.judge(kind: string?, invulnerable: boolean, guard: Outcome?, mayStillParry: boolean): Verdict
	if invulnerable and AttackKinds.canDodge(kind) then
		return "dodged"
	elseif not AttackKinds.canGuard(kind) then
		return "hit"
	elseif guard then
		return guard
	end
	return if mayStillParry then "wait" else "hit"
end

-- The definition to run: with varied on and a type that has variedCombos, those take the place of its combos
function AttackKinds.definitionFor<T>(definition: T, varied: boolean): T
	local fields = definition :: any
	if not varied or not fields.variedCombos then
		return definition
	end
	local copy = table.clone(fields)
	copy.combos = fields.variedCombos
	return (table.freeze(copy) :: any) :: T
end

return AttackKinds
