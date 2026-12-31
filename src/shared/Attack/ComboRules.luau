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

-- What the combo remembers after a roll that starts now, so that the roll does not reset it. A roll from a live combo
-- leaves it where a chain is open: the next attack can start as the roll ends and for as long as the window normally
-- lasts. A swing rolled out of counts, also before its hit. Nothing chains from the finisher, so it starts again.
function ComboRules.afterRoll(last: Last?, now: number, combo: Combo, rollDuration: number): Last?
	if not last then
		return nil
	end
	local hit = combo.hits[last.step]
	if not hit.chainAt or now - last.startedAt > hit.duration + combo.resetDelay then
		return nil
	end
	-- Dated back so the roll ends at chainAt
	return { step = last.step, startedAt = now + rollDuration - hit.chainAt }
end

-- What the combo remembers after a charged slash that starts now: nothing chains from it, and the next attack can
-- start when its duration is over. Recorded as a finisher that began early enough to end then.
function ComboRules.afterCharge(now: number, combo: Combo, duration: number): Last
	local finisher = #combo.hits
	return { step = finisher, startedAt = now + duration - combo.hits[finisher].duration }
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
