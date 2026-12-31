--!strict
-- When a roll may start and what it does at each moment. Plain values only, used by both sides.
-- startedAt is when the latest roll began, nil if there was none.

local DodgeRules = {}

function DodgeRules.canStart(startedAt: number?, now: number, cooldown: number, slack: number): boolean
	return startedAt == nil or now - startedAt >= cooldown - slack
end

function DodgeRules.isWithin(startedAt: number?, now: number, duration: number): boolean
	return startedAt ~= nil and now - startedAt < duration
end

-- How long ago a dodge counts as pressed. claimed is what the client says, on the server's clock. It is never more
-- than cap before now, nor after it. Nil if it is not a finite number, so the request is nonsense.
function DodgeRules.pressAge(claimed: unknown, now: number, cap: number): number?
	-- NaN is the only number that is not equal to itself
	if type(claimed) ~= "number" or claimed ~= claimed or math.abs(claimed) == math.huge then
		return nil
	end
	return math.clamp(now - claimed, 0, cap)
end

-- Did the roll protect at this moment? Unlike isWithin, a moment before the roll began is not covered, because a hit is
-- judged after it lands and a press made after the blade must not count.
function DodgeRules.covers(startedAt: number?, at: number, duration: number): boolean
	return startedAt ~= nil and at >= startedAt and at - startedAt < duration
end

-- Studs per second this long into the roll: fastest at the start, covering distance over the whole duration
function DodgeRules.speed(elapsed: number, distance: number, duration: number, startSpeed: number): number
	local progress = math.clamp(elapsed / duration, 0, 1)
	local share = startSpeed + (2 - 2 * startSpeed) * progress
	return distance / duration * share
end

return DodgeRules
