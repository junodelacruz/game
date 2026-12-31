--!strict
-- Which players are stunned, by a broken guard, a parried blow or a heavy hit. A module of its own, so that the services GuardService itself uses can
-- ask without a circle of requires.

local Stagger = {}

local untils: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any

-- at is in os.clock time; nil ends it
function Stagger.set(player: Player, at: number?)
	untils[player] = at :: any
end

-- When the latest stun ends, also one that is over; the immunity counts from it
function Stagger.endsAt(player: Player): number?
	return untils[player]
end

function Stagger.isStaggered(player: Player): boolean
	local at = untils[player]
	return at ~= nil and os.clock() < at
end

return Stagger
