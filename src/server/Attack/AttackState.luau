--!strict
-- The rules for one player's attacks. Plain values only, so they can be tested without Roblox.
-- A state is never edited. A change makes a new one, and a refused request returns the same table.

local AttackState = {}

export type Timing = { duration: number, cooldownSlack: number }
export type Swing = {} -- one attack; each is its own table, so an old one cannot land

export type State = {
	readyAt: number, -- no new attack before this
	swing: Swing?, -- an attack that has not hit yet
}

function AttackState.new(): State
	return table.freeze({ readyAt = 0 })
end

-- A new character is not swinging. The cooldown carries over, so dying does not reset it.
function AttackState.respawn(state: State): State
	return table.freeze({ readyAt = state.readyAt })
end

-- A client's attack request. ready is whether the player may attack at all.
-- The caller waits hitTime, then calls land with the new state's swing.
function AttackState.request(state: State, ready: boolean, now: number, timing: Timing): State
	if not ready or now < state.readyAt then
		return state
	end
	return table.freeze({
		readyAt = now + timing.duration - timing.cooldownSlack,
		swing = table.freeze({}),
	})
end

-- The hit moment. True if this swing is still the pending one and was not cancelled,
-- by sheathing or dying for example.
function AttackState.land(state: State, swing: Swing, ready: boolean): (State, boolean)
	if state.swing ~= swing then
		return state, false
	end
	return table.freeze({ readyAt = state.readyAt }), ready
end

return AttackState
