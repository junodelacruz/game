--!strict
-- Whether the guard may go up, and when it comes down. Plain values only.

local GuardLogic = {}

export type Input = {
	inCombat: boolean,
	alive: boolean,
	drawn: unknown, -- the sword's character attributes
	inHand: unknown,
	grounded: boolean,
	seated: boolean,
	typing: boolean,
	talking: boolean, -- in a conversation
	broken: boolean, -- the guard broke and may not go up yet
}

function GuardLogic.canGuard(input: Input): boolean
	return input.inCombat
		and input.alive
		and input.drawn == true
		and input.inHand == true
		and input.grounded
		and not input.seated
		and not input.typing
		and not input.talking
		and not input.broken
end

-- A released key still holds the guard up for minHold
function GuardLogic.shouldLower(held: boolean, elapsed: number, minHold: number, canGuard: boolean): boolean
	return not canGuard or (not held and elapsed >= minHold)
end

return GuardLogic
