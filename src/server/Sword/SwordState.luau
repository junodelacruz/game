--!strict
-- The rules for holding a sword. Plain values only, so they can be tested without Roblox.
-- A state is never edited. A change makes a new one, and a refused request returns the same table.
--
-- drawn is what was asked for and inHand is where the sword is. They differ while a swap is pending:
-- the caller waits pending.delay seconds, then calls swap.

local SwordState = {}

export type Clip = { length: number, swapTime: number }
export type Style = { draw: Clip, sheathe: Clip }
export type Swap = { inHand: boolean, delay: number }

export type State = {
	hasSword: boolean,
	drawn: boolean,
	inHand: boolean,
	pending: Swap?,
	busyUntil: number?, -- the draw key is ignored until the clip ends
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

-- Sets drawn and replaces any pending swap, which cancels it
local function change(state: State, drawn: boolean, now: number, style: Style): State
	local new = table.clone(state)
	new.drawn = drawn
	new.pending = nil
	new.busyUntil = nil
	-- Turning back before the swap leaves nothing to move, so there is no clip to wait for
	if drawn ~= state.inHand then
		local clip = if drawn then style.draw else style.sheathe
		new.pending = table.freeze({ inHand = drawn, delay = clip.swapTime })
		new.busyUntil = now + clip.length
	end
	return table.freeze(new)
end

-- The times to use. With enabled false, the sword moves at once and nothing waits for a clip.
function SwordState.timings(style: Style, enabled: boolean): Style
	if enabled then
		return style
	end
	local instant = { length = 0, swapTime = 0 }
	return { draw = instant, sheathe = instant }
end

function SwordState.new(): State
	return table.freeze({ hasSword = false, drawn = false, inHand = false, inDialogue = false })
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
	return with(state, { hasSword = true, drawn = false, inHand = false })
end

-- alive is false for a dead character and for no character
-- Does not wait for a clip to end: a newer change replaces the pending swap
function SwordState.setDrawn(state: State, drawn: boolean, alive: boolean, now: number, style: Style): State
	if not alive or not state.hasSword or state.inDialogue or state.drawn == drawn then
		return state
	end
	return change(state, drawn, now, style)
end

function SwordState.setInDialogue(state: State, inDialogue: boolean, now: number, style: Style): State
	if state.inDialogue == inDialogue then
		return state
	end
	local new = with(state, { inDialogue = inDialogue })
	if inDialogue and new.drawn then
		return change(new, false, now, style)
	end
	return new
end

-- Moves the sword, if this swap is still the pending one. A dead character's sword stays where it is.
function SwordState.swap(state: State, pending: Swap, alive: boolean): State
	if not alive or state.pending ~= pending then
		return state
	end
	local new = table.clone(state)
	new.inHand = pending.inHand
	new.pending = nil
	return table.freeze(new)
end

-- A client's draw request: the value can be anything, requests are rate limited,
-- and one made while a clip is playing is ignored
function SwordState.requestDrawn(
	state: State,
	value: unknown,
	alive: boolean,
	now: number,
	cooldown: number,
	style: Style
): State
	if type(value) ~= "boolean" then
		return state
	end
	if state.lastRequest and now - state.lastRequest < cooldown then
		return state
	end
	if state.busyUntil and now < state.busyUntil then
		return state
	end
	return SwordState.setDrawn(with(state, { lastRequest = now }), value, alive, now, style)
end

-- No cooldown: a dropped message would leave the server wrong about the conversation
function SwordState.requestInDialogue(state: State, value: unknown, now: number, style: Style): State
	if type(value) ~= "boolean" then
		return state
	end
	return SwordState.setInDialogue(state, value, now, style)
end

return SwordState
