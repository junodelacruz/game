--!strict
-- Which attack of the combo may start, and when. Plain values only. The client uses next() to pick the attack a
-- click starts, and the server uses allows() to check the step number the client sent.

local ComboRules = {}

export type Hit = {
	duration: number, -- the whole swing; attack 1 can start after it
	chainAt: number?, -- when the next attack of the chain can start; nil for the last one
}
export type Combo = { hits: { Hit }, resetDelay: number }
export type Last = { step: number, startedAt: number } -- the latest attack that started
export type Slack = { early: number, late: number } -- how far off a request may arrive, because of the network

local function canChain(last: Last, now: number, combo: Combo, early: number, late: number): boolean
	local hit = combo.hits[last.step]
	local elapsed = now - last.startedAt
	return hit.chainAt ~= nil and elapsed >= hit.chainAt - early and elapsed <= hit.duration + combo.resetDelay + late
end

local function canRestart(last: Last, now: number, combo: Combo, early: number): boolean
	return now - last.startedAt >= combo.hits[last.step].duration - early
end

-- The step an attack starting now would be, or nil if it is too soon for any
function ComboRules.next(last: Last?, now: number, combo: Combo): number?
	if not last then
		return 1
	elseif canChain(last, now, combo, 0, 0) then
		return last.step + 1
	elseif canRestart(last, now, combo, 0) then
		return 1
	end
	return nil
end

-- May the step a client asked for start now? step can be anything a client can send.
-- Restarting waits for the whole swing, so repeating attack 1 is never faster than chaining.
function ComboRules.allows(last: Last?, step: unknown, now: number, combo: Combo, slack: Slack): boolean
	if step == 1 then
		return last == nil or canRestart(last, now, combo, slack.early)
	end
	return last ~= nil and step == last.step + 1 and canChain(last, now, combo, slack.early, slack.late)
end

return ComboRules
