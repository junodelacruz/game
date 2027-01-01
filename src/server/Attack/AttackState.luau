--!strict
-- The rules for one player's attacks. Plain values only, so they can be tested without Roblox.
-- A state is never edited. A change makes a new one, and a refused request returns the same table.

local AttackState = {}

-- One attack of the combo, or step 0 for a charged slash or a dash swing (which hit twice); each is its own table, so an old one cannot land
export type Swing = { step: number }
export type Last = { step: number, startedAt: number }
-- May this step start now, after that attack? ComboRules.allows with the config filled in. The caller passes it in,
-- because a module in server can only reach one in shared through Roblox services, which tests do not have.
export type Allows = (last: Last?, step: unknown, now: number) -> boolean

export type State = {
	last: Last?, -- the latest attack that started; it limits what may start next
	swing: Swing?, -- an attack that has not hit yet
	chargeFrom: number?, -- while charging: when the swing that became the charge started
	freeAt: number?, -- after a charged slash or a dash swing: from when it may be cut short
}

function AttackState.new(): State
	return table.freeze({})
end

-- A new character is not swinging or charging. The last attack carries over, so dying does not reset the cooldown.
function AttackState.respawn(state: State): State
	return table.freeze({ last = state.last })
end

-- What the combo remembers after a roll, ComboRules.afterRoll with the config filled in; passed in like Allows
export type AfterRoll = (last: Last?) -> Last?

-- A roll drops the pending hit or the charge. The combo carries on.
function AttackState.cancel(state: State, afterRoll: AfterRoll): State
	local last = afterRoll(state.last)
	return table.freeze({ last = if last then table.freeze(last) else nil })
end

-- A broken guard drops the pending hit or charge, and the combo is over
function AttackState.stagger(_: State): State
	return AttackState.new()
end

-- A client's attack request. ready is whether the player may attack at all, and step is the attack of the combo the
-- client asked for: anything it can send, where nothing means the first.
-- The caller waits that step's hitTime, then calls land with the new state's swing.
function AttackState.request(state: State, ready: boolean, step: unknown, now: number, allows: Allows): State
	local wanted = if step == nil then 1 else step
	if not ready or not allows(state.last, wanted, now) then
		return state
	end
	local accepted = wanted :: number -- the rules allow nothing else
	return table.freeze({
		last = table.freeze({ step = accepted, startedAt = now }),
		swing = table.freeze({ step = accepted }),
	})
end

-- The client kept the button down: the pending swing becomes a charge and will not land. The combo is over. Too late
-- once the swing has landed. longEnough says whether it was held that long, ChargeRules with the config filled in.
function AttackState.charge(state: State, ready: boolean, now: number, longEnough: (held: number) -> boolean): State
	local swing, last = state.swing, state.last
	if not ready or not swing or swing.step == 0 or not last or not longEnough(now - last.startedAt) then
		return state
	end
	return table.freeze({ chargeFrom = last.startedAt })
end

-- A charge that is given up, by raising the guard for example
function AttackState.dropCharge(state: State): State
	if not state.chargeFrom then
		return state
	end
	return table.freeze({})
end

-- The button is let go: the charged slash starts, and the caller lands its swing like any other. after is
-- ComboRules.afterCharge and freeFor the release's recoverAt, both with the config filled in. Also returns how long
-- the button was held, by the server's clock, or nil if refused.
function AttackState.release(
	state: State,
	ready: boolean,
	now: number,
	longEnough: (held: number) -> boolean,
	after: (now: number) -> Last,
	freeFor: number
): (State, number?)
	local from = state.chargeFrom
	if not ready or not from or not longEnough(now - from) then
		return state, nil
	end
	local released = table.freeze({
		last = table.freeze(after(now)),
		swing = table.freeze({ step = 0 }),
		freeAt = now + freeFor,
	})
	return released, now - from
end

-- A dash swing: like the charged slash, a swing of its own that nothing chains from. ready is the caller's every
-- condition, the run and the cooldown included. after and freeFor are as in release. Refused while the last swing is
-- still going.
function AttackState.dash(
	state: State,
	ready: boolean,
	now: number,
	allows: Allows,
	after: (now: number) -> Last,
	freeFor: number
): State
	if not ready or not allows(state.last, 1, now) then
		return state
	end
	return table.freeze({
		last = table.freeze(after(now)),
		swing = table.freeze({ step = 0 }),
		freeAt = now + freeFor,
	})
end

-- The hit moment. True if this swing is still the pending one and was not cancelled,
-- by sheathing or dying for example. more is true if this swing has another hit to come, and then it stays pending.
function AttackState.land(state: State, swing: Swing, ready: boolean, more: boolean?): (State, boolean)
	if state.swing ~= swing then
		return state, false
	end
	if more and ready then
		return state, true
	end
	return table.freeze({ last = state.last, freeAt = state.freeAt }), ready
end

return AttackState
