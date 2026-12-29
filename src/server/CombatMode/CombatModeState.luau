--!strict
-- The rules for one player's combat mode. Plain values only, so they can be tested without Roblox.
-- A state is never edited. A change makes a new one, and no change returns the same table.
--
-- A source is a reason to be in combat, such as an area or later a quest. Combat lasts while any
-- source is on, and for a short delay after the last one goes off.

local CombatModeState = {}

export type State = {
	inCombat: boolean,
	leaveAt: number?, -- when combat ends, while no source is on
	sources: { [string]: boolean },
}

local function make(inCombat: boolean, leaveAt: number?, sources: { [string]: boolean }): State
	return table.freeze({ inCombat = inCombat, leaveAt = leaveAt, sources = table.freeze(sources) })
end

function CombatModeState.new(): State
	return make(false, nil, {})
end

function CombatModeState.setSource(state: State, source: string, active: boolean): State
	if (state.sources[source] == true) == active then
		return state
	end
	local sources = table.clone(state.sources)
	sources[source] = if active then true else nil
	return make(state.inCombat, state.leaveAt, sources)
end

-- Ends combat at once and drops any pending leave, for death and respawn. Sources are kept.
function CombatModeState.reset(state: State): State
	if not state.inCombat and not state.leaveAt then
		return state
	end
	return make(false, nil, table.clone(state.sources))
end

-- Brings the mode up to date. alive is false for a dead character and for no character.
function CombatModeState.update(state: State, alive: boolean, now: number, leaveDelay: number): State
	if not alive then
		return CombatModeState.reset(state)
	end
	if next(state.sources) then
		if state.inCombat and not state.leaveAt then
			return state
		end
		return make(true, nil, table.clone(state.sources))
	end
	if not state.inCombat then
		return state
	end
	if not state.leaveAt then
		return make(true, now + leaveDelay, {})
	end
	if now >= state.leaveAt then
		return make(false, nil, {})
	end
	return state
end

return CombatModeState
