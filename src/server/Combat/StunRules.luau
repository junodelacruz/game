--!strict
-- When a player or an enemy is stunned. Plain numbers only: each keeps the time its latest stun ends.

local StunRules = {}

function StunRules.isStunned(untilTime: number?, now: number): boolean
	return untilTime ~= nil and now < untilTime
end

-- Stunned, or stunned a moment ago: no heavy hit or full stagger meter stuns again yet
function StunRules.isImmune(untilTime: number?, now: number, immunity: number): boolean
	return untilTime ~= nil and now < untilTime + immunity
end

-- When the stun of a heavy hit ends, or nil if there is none: none starts during a stun or within immunity of one
function StunRules.heavy(untilTime: number?, now: number, duration: number, immunity: number): number?
	if StunRules.isImmune(untilTime, now, immunity) then
		return nil
	end
	return now + duration
end

-- A stun from a full stagger meter or a broken guard: always given, and never cuts a longer one short
function StunRules.earned(untilTime: number?, now: number, duration: number): number
	return math.max(untilTime or 0, now + duration)
end

return StunRules
