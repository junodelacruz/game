--!strict
-- When a roll may start and what it does at each moment. Plain values only, used by both sides.
-- startedAt is when the latest roll began, nil if there was none.

local DodgeRules = {}

-- interval is from the start of one roll to the soonest start of the next
function DodgeRules.canStart(startedAt: number?, now: number, interval: number, slack: number): boolean
	return startedAt == nil or now - startedAt >= interval - slack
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

-- When the latest roll protects, and the one before it: a hit is judged after it lands, and the next roll of a chain
-- may have begun by then
export type Protection = { from: number, to: number, lastFrom: number?, lastTo: number? }

-- The protection after a roll pressed at pressedAt. Protection never runs on from the roll before: at least gap is
-- left open between the two, however close together a client claims to have pressed.
function DodgeRules.protect(previous: Protection?, pressedAt: number, duration: number, gap: number): Protection
	local from = if previous then math.max(pressedAt, previous.to + gap) else pressedAt
	return table.freeze({
		from = from,
		to = math.max(from, pressedAt + duration),
		lastFrom = if previous then previous.from else nil,
		lastTo = if previous then previous.to else nil,
	})
end

-- Did a roll protect at this moment? A moment before the roll began is not covered, because a press made after the
-- blade must not count.
function DodgeRules.protects(protection: Protection?, at: number): boolean
	if not protection then
		return false
	end
	local lastFrom, lastTo = protection.lastFrom, protection.lastTo
	return (at >= protection.from and at < protection.to)
		or (lastFrom ~= nil and lastTo ~= nil and at >= lastFrom and at < lastTo)
end

-- Studs per second this long into the roll: fastest at the start, covering distance over the whole duration
function DodgeRules.speed(elapsed: number, distance: number, duration: number, startSpeed: number): number
	local progress = math.clamp(elapsed / duration, 0, 1)
	local share = startSpeed + (2 - 2 * startSpeed) * progress
	return distance / duration * share
end

return DodgeRules
