--!strict
local SwordState = require("./SwordState")
local Config = require("../../shared/Config/Sword")

local COOLDOWN = 0.25
local STYLE = Config.styles.back -- the real clip times
local NO_CLIP = { length = 0, swapTime = 0 }
local INSTANT: SwordState.Style = { draw = NO_CLIP, sheathe = NO_CLIP }

local function setDrawn(state: SwordState.State, value: boolean, alive: boolean, now: number?): SwordState.State
	return SwordState.setDrawn(state, value, alive, now or 0, STYLE)
end

local function setInDialogue(state: SwordState.State, value: boolean, now: number?): SwordState.State
	return SwordState.setInDialogue(state, value, now or 0, STYLE)
end

local function requestInDialogue(state: SwordState.State, value: unknown): SwordState.State
	return SwordState.requestInDialogue(state, value, 0, STYLE)
end

local function pendingOf(state: SwordState.State): SwordState.Swap
	return assert(state.pending, "expected a pending swap")
end

-- Carries out the pending swap, as the server does once its delay is over
local function swap(state: SwordState.State): SwordState.State
	return SwordState.swap(state, pendingOf(state), true)
end

local function armed(): SwordState.State
	return SwordState.give(SwordState.new())
end

local function drawn(): SwordState.State
	return swap(setDrawn(armed(), true, true))
end

local function request(state: SwordState.State, value: unknown, now: number): SwordState.State
	return SwordState.requestDrawn(state, value, true, now, COOLDOWN, STYLE)
end

return {
	["a new sword is sheathed"] = function()
		local state = armed()
		assert(state.hasSword and not state.drawn, "expected a sheathed sword")
	end,
	["draws and sheathes"] = function()
		local state = drawn()
		assert(state.drawn, "expected drawn")
		assert(not setDrawn(state, false, true).drawn, "expected sheathed")
	end,
	["giving again keeps the sword drawn"] = function()
		local state = drawn()
		assert(SwordState.give(state) == state, "expected no change")
	end,
	["cannot draw without a sword"] = function()
		local state = SwordState.new()
		assert(setDrawn(state, true, true) == state, "expected refusal")
	end,
	["cannot draw when dead or without a character"] = function()
		local state = armed()
		assert(setDrawn(state, true, false) == state, "expected refusal")
		assert(not SwordState.requestDrawn(state, true, false, 0, COOLDOWN, STYLE).drawn, "expected refusal")
	end,
	["cannot sheathe when dead"] = function()
		local state = drawn()
		assert(setDrawn(state, false, false) == state, "expected refusal")
	end,
	["entering dialogue sheathes"] = function()
		local state = setInDialogue(drawn(), true)
		assert(state.inDialogue and not state.drawn, "expected sheathed and in dialogue")
	end,
	["cannot draw in dialogue"] = function()
		local state = setInDialogue(armed(), true)
		assert(setDrawn(state, true, true) == state, "expected refusal")
	end,
	["leaving dialogue allows drawing but does not draw"] = function()
		local state = setInDialogue(setInDialogue(drawn(), true), false)
		assert(not state.drawn, "expected still sheathed")
		assert(setDrawn(state, true, true).drawn, "expected drawn")
	end,
	["dialogue is remembered until the sword arrives"] = function()
		local state = SwordState.give(setInDialogue(SwordState.new(), true))
		assert(not setDrawn(state, true, true).drawn, "expected refusal")
	end,
	["rapid toggles are dropped"] = function()
		-- no clip times, so only the cooldown is at work here
		local function quick(state: SwordState.State, value: boolean, now: number): SwordState.State
			return SwordState.requestDrawn(state, value, true, now, COOLDOWN, INSTANT)
		end
		local state = quick(armed(), true, 10)
		state = quick(state, false, 10.1)
		assert(state.drawn, "expected the second request dropped")
		state = quick(state, false, 10.2)
		assert(state.drawn, "expected the third request dropped")
		-- dropped requests do not push the cooldown back
		state = quick(state, false, 10.25)
		assert(not state.drawn, "expected sheathed after the cooldown")
	end,
	["a refused request still counts against the cooldown"] = function()
		local state = request(setInDialogue(armed(), true), true, 10)
		state = setInDialogue(state, false)
		assert(not request(state, true, 10.1).drawn, "expected dropped")
	end,
	["a draw request must be a boolean"] = function()
		local state = armed()
		for _, value in { 1, "true", {} } :: { unknown } do
			assert(request(state, value, 10) == state, "expected refusal")
		end
		assert(request(state, nil, 10) == state, "expected refusal")
	end,
	["a dialogue request must be a boolean"] = function()
		local state = drawn()
		assert(requestInDialogue(state, "true") == state, "expected refusal")
		assert(requestInDialogue(state, nil) == state, "expected refusal")
		assert(not requestInDialogue(state, true).drawn, "expected sheathed")
	end,
	["respawn takes the sword and ends the dialogue"] = function()
		local state = SwordState.respawn(setInDialogue(drawn(), true))
		assert(not state.hasSword and not state.drawn and not state.inDialogue, "expected a fresh state")
		assert(not SwordState.give(state).drawn, "expected sheathed")
	end,
	["drawn is set at once and the sword moves at the draw's swap time"] = function()
		local state = setDrawn(armed(), true, true)
		assert(state.drawn and not state.inHand, "expected the sword still on the back")
		assert(assert(state.pending).delay == 7 / 30, "expected the draw's swap time")
		state = swap(state)
		assert(state.inHand and state.pending == nil, "expected the sword in hand")
	end,
	["sheathing moves the sword at the sheathe's swap time"] = function()
		local state = setDrawn(drawn(), false, true)
		assert(not state.drawn and state.inHand, "expected the sword still in hand")
		assert(assert(state.pending).delay == 14 / 30, "expected the sheathe's swap time")
		assert(not swap(state).inHand, "expected the sword on the back")
	end,
	["the draw key is ignored until the clip ends"] = function()
		local state = swap(request(armed(), true, 10))
		assert(request(state, false, 10.59) == state, "expected ignored during the draw")
		state = request(state, false, 10.6)
		assert(not state.drawn, "expected sheathing")
		state = swap(state)
		assert(request(state, true, 10.6 + STYLE.sheathe.length - 0.01) == state, "expected ignored during the sheathe")
		assert(request(state, true, 10.6 + STYLE.sheathe.length + 0.01).drawn, "expected drawing")
	end,
	["another change does not wait for the clip"] = function()
		local state = swap(request(armed(), true, 10))
		assert(not setDrawn(state, false, true, 10.3).drawn, "expected sheathing")
	end,
	["dialogue before the swap cancels the draw"] = function()
		local drawing = request(armed(), true, 10)
		local state = setInDialogue(drawing, true, 10.1)
		assert(not state.drawn and not state.inHand, "expected sheathed")
		assert(state.pending == nil and state.busyUntil == nil, "expected nothing to wait for")
		assert(SwordState.swap(state, pendingOf(drawing), true) == state, "expected the draw cancelled")
	end,
	["dialogue after the swap plays the sheathe"] = function()
		local state = setInDialogue(swap(request(armed(), true, 10)), true, 10.3)
		assert(not state.drawn and state.inHand, "expected the sword still in hand")
		assert(assert(state.pending).delay == 14 / 30, "expected the sheathe's swap time")
		assert(state.busyUntil == 10.3 + STYLE.sheathe.length, "expected the sheathe's length")
		assert(not swap(state).inHand, "expected the sword on the back")
	end,
	["a newer change cancels the pending swap"] = function()
		local sheathing = setDrawn(drawn(), false, true)
		local state = setDrawn(sheathing, true, true)
		assert(state.drawn and state.inHand and state.pending == nil, "expected the sword kept in hand")
		assert(SwordState.swap(state, pendingOf(sheathing), true) == state, "expected the sheathe cancelled")
	end,
	["an old swap does not move the sword early"] = function()
		local first = setDrawn(armed(), true, true)
		local state = setDrawn(setDrawn(first, false, true), true, true)
		assert(SwordState.swap(state, pendingOf(first), true) == state, "expected the old swap ignored")
		assert(swap(state).inHand, "expected the new swap to work")
	end,
	["death cancels the pending swap"] = function()
		local state = setDrawn(armed(), true, true)
		assert(SwordState.swap(state, pendingOf(state), false) == state, "expected no move")
	end,
	["respawn cancels the pending swap"] = function()
		local drawing = request(armed(), true, 10)
		local state = SwordState.give(SwordState.respawn(drawing))
		assert(state.pending == nil and state.busyUntil == nil, "expected nothing pending")
		assert(SwordState.swap(state, pendingOf(drawing), true) == state, "expected no move")
		assert(request(state, true, 10.3).drawn, "expected the new character not locked")
	end,
	["a style with no clip times only has the cooldown"] = function()
		local state = SwordState.requestDrawn(armed(), true, true, 10, COOLDOWN, INSTANT)
		assert(assert(state.pending).delay == 0, "expected no delay")
		state = SwordState.requestDrawn(swap(state), false, true, 10.25, COOLDOWN, INSTANT)
		assert(not state.drawn, "expected no lock")
	end,
	["config: every style swaps before its clip ends"] = function()
		assert(Config.styles[Config.style], "the sword's style exists")
		for name, style in Config.styles do
			for _, clip in { style.draw, style.sheathe } do
				assert(string.match(clip.id, "^rbxassetid://%d+$"), name)
				assert(clip.swapTime > 0 and clip.swapTime < clip.length, name)
			end
		end
	end,
	["is ready only while the sword is in the hand and staying there"] = function()
		local drawing = request(armed(), true, 10)
		assert(not SwordState.isReady(drawing), "still on the back")
		local held = swap(drawing)
		assert(SwordState.isReady(held), "in the hand")
		assert(not SwordState.isReady(setDrawn(held, false, true)), "being sheathed")
	end,
	["respawn keeps the cooldown"] = function()
		local state = SwordState.give(SwordState.respawn(request(armed(), true, 10)))
		assert(not request(state, true, 10.1).drawn, "expected dropped")
	end,
}
