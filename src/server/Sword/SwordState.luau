--!strict
-- The rules for holding a sword. Plain values only, so they can be tested without Roblox.
-- A state is never edited. A change makes a new one, and a refused request returns the same table.

local SwordState = {}

export type State = {
	hasSword: boolean,
	drawn: boolean,
	inDialogue: boolean,
	lastRequest: number?, -- when the last draw request was let through
}

local function with(state: State, changes: { [string]: any }): State
	local new: any = table.clone(state)
	for key, value in changes do
		new[key] = value
	end
	return table.freeze(new)
end

function SwordState.new(): State
	return table.freeze({ hasSword = false, drawn = false, inDialogue = false })
end

-- A new character has no sword and is not talking. The cooldown carries over, so dying does not reset it.
function SwordState.respawn(state: State): State
	return with(SwordState.new(), { lastRequest = state.lastRequest })
end

-- A new sword starts sheathed. Giving a second one changes nothing.
function SwordState.give(state: State): State
	if state.hasSword then
		return state
	end
	return with(state, { hasSword = true, drawn = false })
end

-- alive is false for a dead character and for no character
function SwordState.setDrawn(state: State, drawn: boolean, alive: boolean): State
	if not alive or not state.hasSword or state.inDialogue or state.drawn == drawn then
		return state
	end
	return with(state, { drawn = drawn })
end

function SwordState.setInDialogue(state: State, inDialogue: boolean): State
	if state.inDialogue == inDialogue then
		return state
	end
	return with(state, { inDialogue = inDialogue, drawn = state.drawn and not inDialogue })
end

-- A client's draw request: the value can be anything, and requests are rate limited
function SwordState.requestDrawn(state: State, value: unknown, alive: boolean, now: number, cooldown: number): State
	if type(value) ~= "boolean" then
		return state
	end
	if state.lastRequest and now - state.lastRequest < cooldown then
		return state
	end
	return SwordState.setDrawn(with(state, { lastRequest = now }), value, alive)
end

-- No cooldown: a dropped message would leave the server wrong about the conversation
function SwordState.requestInDialogue(state: State, value: unknown): State
	if type(value) ~= "boolean" then
		return state
	end
	return SwordState.setInDialogue(state, value)
end

return SwordState
