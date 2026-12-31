--!strict
-- When a player's guard was up, and what it does to a hit that lands at some moment. Plain values only.
-- A state is never edited. A change makes a new one, and nothing changing returns the same table.
--
-- It keeps the last few spans of guarding, not just the current one, because a hit is judged a little after it lands:
-- the guard may have come down, or gone up again, in between.

local GuardRules = {}

-- pressed is set when the guard went up later than the key; the parry window counts from the key
export type Span = { from: number, to: number?, canParry: boolean, pressed: number? }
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
-- that can parry, and only if the press before it was at least rearm earlier. pressed is given when the guard only goes
-- up after the press, because a swing was still under way.
function GuardRules.raise(state: State, at: number, fresh: boolean, rearm: number, pressed: number?): State
	local last = state.spans[#state.spans]
	if last and not last.to then
		return state
	end
	local from = if last and last.to then math.max(at, last.to) else at
	local press = pressed or from
	local canParry = fresh and (state.pressedAt == nil or press - state.pressedAt >= rearm)
	local spans = table.clone(state.spans)
	table.insert(spans, table.freeze({ from = from, to = nil, canParry = canParry, pressed = pressed }))
	return with(spans, if fresh then press else state.pressedAt)
end

-- The guard comes down, but not before it has been up for minHold
function GuardRules.lower(state: State, at: number, minHold: number): State
	local last = state.spans[#state.spans]
	if not last or last.to then
		return state
	end
	local spans = table.clone(state.spans)
	local span = table.clone(last)
	span.to = math.max(at, last.from + minHold)
	spans[#spans] = table.freeze(span)
	return with(spans, state.pressedAt)
end

-- What the guard did to a hit at hitAt: nil if it was not up. A new press up to parryLate after the blade still parries,
-- because one made as the blade arrives on screen is stamped a few frames after it. Only a press that could parry gets
-- that; a late one never blocks.
function GuardRules.judge(state: State, hitAt: number, parryWindow: number, parryLate: number): Outcome?
	for _, span in state.spans do
		if hitAt >= span.from and (not span.to or hitAt < span.to) then
			return if span.canParry and hitAt - (span.pressed or span.from) <= parryWindow then "parry" else "block"
		end
	end
	for _, span in state.spans do
		if span.canParry and span.from > hitAt and span.from - hitAt <= parryLate then
			return "parry"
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

export type Blade = {
	-- The enemy: the way it faces (one long, flat) and its attack's reach
	lookX: number,
	lookZ: number,
	range: number,
	halfAngle: number,
	-- From the defender to the enemy, and the way the defender faces
	toX: number,
	toZ: number,
	defenderX: number,
	defenderZ: number,
}

-- Would this blade reach a guard that faces it? The server decides; this only says whether this screen may show the
-- block or parry as the blade arrives, so it must not for a swing that visibly misses.
function GuardRules.bladeMeets(blade: Blade, guardHalfAngle: number, margin: number): boolean
	local distance = math.sqrt(blade.toX * blade.toX + blade.toZ * blade.toZ)
	if distance > blade.range + margin then
		return false
	end
	return GuardRules.covers(blade.lookX, blade.lookZ, -blade.toX, -blade.toZ, blade.halfAngle)
		and GuardRules.covers(blade.defenderX, blade.defenderZ, blade.toX, blade.toZ, guardHalfAngle)
end

-- The server's answer repeats what this screen already showed
function GuardRules.isRepeat(
	shown: { outcome: string, at: number }?,
	outcome: string,
	now: number,
	within: number
): boolean
	return shown ~= nil and shown.outcome == outcome and now - shown.at <= within
end

return GuardRules
