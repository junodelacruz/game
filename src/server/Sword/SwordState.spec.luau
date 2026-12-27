--!strict
local SwordState = require("./SwordState")

local COOLDOWN = 0.25

local function armed(): SwordState.State
	return SwordState.give(SwordState.new())
end

local function drawn(): SwordState.State
	return SwordState.setDrawn(armed(), true, true)
end

local function request(state: SwordState.State, value: unknown, now: number): SwordState.State
	return SwordState.requestDrawn(state, value, true, now, COOLDOWN)
end

return {
	["a new sword is sheathed"] = function()
		local state = armed()
		assert(state.hasSword and not state.drawn, "expected a sheathed sword")
	end,
	["draws and sheathes"] = function()
		local state = drawn()
		assert(state.drawn, "expected drawn")
		assert(not SwordState.setDrawn(state, false, true).drawn, "expected sheathed")
	end,
	["giving again keeps the sword drawn"] = function()
		local state = drawn()
		assert(SwordState.give(state) == state, "expected no change")
	end,
	["cannot draw without a sword"] = function()
		local state = SwordState.new()
		assert(SwordState.setDrawn(state, true, true) == state, "expected refusal")
	end,
	["cannot draw when dead or without a character"] = function()
		local state = armed()
		assert(SwordState.setDrawn(state, true, false) == state, "expected refusal")
		assert(not SwordState.requestDrawn(state, true, false, 0, COOLDOWN).drawn, "expected refusal")
	end,
	["cannot sheathe when dead"] = function()
		local state = drawn()
		assert(SwordState.setDrawn(state, false, false) == state, "expected refusal")
	end,
	["entering dialogue sheathes"] = function()
		local state = SwordState.setInDialogue(drawn(), true)
		assert(state.inDialogue and not state.drawn, "expected sheathed and in dialogue")
	end,
	["cannot draw in dialogue"] = function()
		local state = SwordState.setInDialogue(armed(), true)
		assert(SwordState.setDrawn(state, true, true) == state, "expected refusal")
	end,
	["leaving dialogue allows drawing but does not draw"] = function()
		local state = SwordState.setInDialogue(SwordState.setInDialogue(drawn(), true), false)
		assert(not state.drawn, "expected still sheathed")
		assert(SwordState.setDrawn(state, true, true).drawn, "expected drawn")
	end,
	["dialogue is remembered until the sword arrives"] = function()
		local state = SwordState.give(SwordState.setInDialogue(SwordState.new(), true))
		assert(not SwordState.setDrawn(state, true, true).drawn, "expected refusal")
	end,
	["rapid toggles are dropped"] = function()
		local state = request(armed(), true, 10)
		state = request(state, false, 10.1)
		assert(state.drawn, "expected the second request dropped")
		state = request(state, false, 10.2)
		assert(state.drawn, "expected the third request dropped")
		-- dropped requests do not push the cooldown back
		state = request(state, false, 10.25)
		assert(not state.drawn, "expected sheathed after the cooldown")
	end,
	["a refused request still counts against the cooldown"] = function()
		local state = request(SwordState.setInDialogue(armed(), true), true, 10)
		state = SwordState.setInDialogue(state, false)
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
		assert(SwordState.requestInDialogue(state, "true") == state, "expected refusal")
		assert(SwordState.requestInDialogue(state, nil) == state, "expected refusal")
		assert(not SwordState.requestInDialogue(state, true).drawn, "expected sheathed")
	end,
	["respawn takes the sword and ends the dialogue"] = function()
		local state = SwordState.respawn(SwordState.setInDialogue(drawn(), true))
		assert(not state.hasSword and not state.drawn and not state.inDialogue, "expected a fresh state")
		assert(not SwordState.give(state).drawn, "expected sheathed")
	end,
	["respawn keeps the cooldown"] = function()
		local state = SwordState.give(SwordState.respawn(request(armed(), true, 10)))
		assert(not request(state, true, 10.1).drawn, "expected dropped")
	end,
}
