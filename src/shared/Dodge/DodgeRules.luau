--!strict
-- When a roll may start and what it does at each moment. Plain values only, used by both sides.
-- startedAt is when the latest roll began, nil if there was none.

local DodgeRules = {}

function DodgeRules.canStart(startedAt: number?, now: number, cooldown: number, slack: number): boolean
	return startedAt == nil or now - startedAt >= cooldown - slack
end

-- Also used for how long a roll protects from damage, with that window as the duration
function DodgeRules.isWithin(startedAt: number?, now: number, duration: number): boolean
	return startedAt ~= nil and now - startedAt < duration
end

-- Studs per second this long into the roll: fastest at the start, covering distance over the whole duration
function DodgeRules.speed(elapsed: number, distance: number, duration: number, startSpeed: number): number
	local progress = math.clamp(elapsed / duration, 0, 1)
	local share = startSpeed + (2 - 2 * startSpeed) * progress
	return distance / duration * share
end

return DodgeRules
