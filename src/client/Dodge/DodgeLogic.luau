--!strict
-- Whether Left Shift rolls, and which way. Plain values only.

local DodgeLogic = {}

export type Input = {
	inCombat: boolean,
	alive: boolean,
	grounded: boolean,
	seated: boolean,
	typing: boolean,
	talking: boolean, -- in a conversation
}

function DodgeLogic.canDodge(input: Input): boolean
	return input.inCombat
		and input.alive
		and input.grounded
		and not input.seated
		and not input.typing
		and not input.talking
end

-- The flat direction of the roll, one long: where the movement keys point, or with none held where the character
-- faces. Nil if neither gives one.
function DodgeLogic.direction(moveX: number, moveZ: number, lookX: number, lookZ: number): (number?, number?)
	local x, z = moveX, moveZ
	if x == 0 and z == 0 then
		x, z = lookX, lookZ
	end
	local length = math.sqrt(x * x + z * z)
	if length < 1e-6 then
		return nil, nil
	end
	return x / length, z / length
end

return DodgeLogic
