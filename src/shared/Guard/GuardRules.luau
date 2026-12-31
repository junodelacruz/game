--!strict
-- When a player's guard was up, and what it does to a hit that lands at some moment. Plain values only.
-- A state is never edited. A change makes a new one, and nothing changing returns the same table.
--
-- It keeps the last few spans of guarding, not just the current one, because a hit is judged a little after it lands:
-- the guard may have come down, or gone up again, in between.

local GuardRules = {}

export type Span = { from: number, to: number?, canParry: boolean }
export type State = {
	spans: { Span }, -- oldest first; only the last can be open (to == nil)
	pressedAt: number?, -- the latest press of the key
}
export type Outcome = "parry" | "block"

local KEPT = 4

function GuardRules.new(): State
	return table.freeze({ spans = table.freeze({}) })
end

local function with(spans: { Span }, pressedAt: number?): State
	while #spans > KEPT do
		table.remove(spans, 1)
	end
	return table.freeze({ spans = table.freeze(spans), pressedAt = pressedAt })
end

-- The guard goes up. fresh is a new press of the key, not a held key raising it again after a swing or a roll; only
-- that can parry, and only if the press before it was at least rearm earlier.
function GuardRules.raise(state: State, at: number, fresh: boolean, rearm: number): State
	local last = state.spans[#state.spans]
	if last and not last.to then
		return state
	end
	local from = if last and last.to then math.max(at, last.to) else at
	local canParry = fresh and (state.pressedAt == nil or from - state.pressedAt >= rearm)
	local spans = table.clone(state.spans)
	table.insert(spans, table.freeze({ from = from, to = nil, canParry = canParry }))
	return with(spans, if fresh then from else state.pressedAt)
end

-- The guard comes down, but not before it has been up for minHold
function GuardRules.lower(state: State, at: number, minHold: number): State
	local last = state.spans[#state.spans]
	if not last or last.to then
		return state
	end
	local spans = table.clone(state.spans)
	spans[#spans] = table.freeze({ from = last.from, to = math.max(at, last.from + minHold), canParry = last.canParry })
	return with(spans, state.pressedAt)
end

-- What the guard did to a hit at hitAt: nil if it was not up. A press after the blade never counts.
function GuardRules.judge(state: State, hitAt: number, parryWindow: number): Outcome?
	for _, span in state.spans do
		if hitAt >= span.from and (not span.to or hitAt < span.to) then
			return if span.canParry and hitAt - span.from <= parryWindow then "parry" else "block"
		end
	end
	return nil
end

-- Is the attacker, toX and toZ away, in front of a defender facing lookX, lookZ (one long)?
function GuardRules.covers(lookX: number, lookZ: number, toX: number, toZ: number, halfAngle: number): boolean
	local distance = math.sqrt(toX * toX + toZ * toZ)
	if distance == 0 then
		return true
	end
	local dot = (lookX * toX + lookZ * toZ) / distance
	return dot >= math.cos(math.rad(halfAngle)) - 1e-9
end

return GuardRules
