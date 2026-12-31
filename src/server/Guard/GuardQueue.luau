--!strict
-- What becomes of a request to raise the guard. The client shows the guard up as soon as it asks and does not ask
-- again, so one that only comes during a swing's tail is remembered, not refused. Plain values only.

local GuardQueue = {}

export type Waiting = { pressed: number, fresh: boolean } -- pressed is in os.clock time
export type Verdict = "raise" | "wait" | "drop"

-- allowed is every condition but the swing; freeAt is when the swing can be left, nil with none
function GuardQueue.decide(allowed: boolean, freeAt: number?, now: number): Verdict
	if not allowed then
		return "drop"
	end
	return if freeAt and now < freeAt then "wait" else "raise"
end

-- From when a remembered guard is up: once the swing was free, however late that is noticed, and never before the press
function GuardQueue.from(pressed: number, freeAt: number?): number
	return if freeAt then math.max(pressed, freeAt) else pressed
end

return GuardQueue
