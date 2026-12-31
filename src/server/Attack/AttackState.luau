--!strict
-- The rules for one player's attacks. Plain values only, so they can be tested without Roblox.
-- A state is never edited. A change makes a new one, and a refused request returns the same table.

local AttackState = {}

-- One attack of the combo; each is its own table, so an old one cannot land
export type Swing = { step: number }
export type Last = { step: number, startedAt: number }
-- May this step start now, after that attack? ComboRules.allows with the config filled in. The caller passes it in,
-- because a module in server can only reach one in shared through Roblox services, which tests do not have.
export type Allows = (last: Last?, step: unknown, now: number) -> boolean

export type State = {
	last: Last?, -- the latest attack that started; it limits what may start next
	swing: Swing?, -- an attack that has not hit yet
}

function AttackState.new(): State
	return table.freeze({})
end

-- A new character is not swinging. The last attack carries over, so dying does not reset the cooldown.
function AttackState.respawn(state: State): State
	return table.freeze({ last = state.last })
end

-- What the combo remembers after a roll, ComboRules.afterRoll with the config filled in; passed in like Allows
export type AfterRoll = (last: Last?) -> Last?

-- A roll drops the pending hit. The combo carries on.
function AttackState.cancel(state: State, afterRoll: AfterRoll): State
	local last = afterRoll(state.last)
	return table.freeze({ last = if last then table.freeze(last) else nil })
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

-- The hit moment. True if this swing is still the pending one and was not cancelled,
-- by sheathing or dying for example.
function AttackState.land(state: State, swing: Swing, ready: boolean): (State, boolean)
	if state.swing ~= swing then
		return state, false
	end
	return table.freeze({ last = state.last }), ready
end

return AttackState
