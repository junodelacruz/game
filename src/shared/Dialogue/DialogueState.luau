--!strict
-- Pure dialogue state machine. States are frozen: every change makes a new one.
-- An action that does not apply returns the same table, so callers can compare with ==.
local Types = require("./Types")

local DialogueState = {}

local function make(phase: Types.Phase, conversation: string, line: number): Types.State
	return table.freeze({ phase = phase, conversation = conversation, line = line })
end

function DialogueState.new(npc: Types.NpcDefinition): Types.State
	return make("new", npc.start, 1)
end

function DialogueState.apply(state: Types.State, action: Types.Action, npc: Types.NpcDefinition): Types.State
	local phase = state.phase

	if phase == "closed" then
		return state
	elseif action == "close" then
		return make("closed", state.conversation, state.line)
	end

	if phase == "new" and action == "open" then
		return make("confirming", state.conversation, state.line)
	elseif phase == "confirming" and action == "accept" then
		return make("talking", npc.start, 1)
	elseif phase == "confirming" and action == "decline" then
		return make("closed", state.conversation, state.line)
	elseif phase == "talking" and action == "advance" then
		if state.line < #npc.conversations[state.conversation].lines then
			return make("talking", state.conversation, state.line + 1)
		end
		return make("finished", state.conversation, state.line)
	elseif phase == "finished" and action == "talkAgain" then
		return make("talking", npc.start, 1)
	end

	return state
end

-- The line to show, or nil when the NPC is not talking
function DialogueState.currentLine(state: Types.State, npc: Types.NpcDefinition): Types.Line?
	if state.phase ~= "talking" then
		return nil
	end
	return npc.conversations[state.conversation].lines[state.line]
end

function DialogueState.confirmText(npc: Types.NpcDefinition): string
	return npc.confirmText or `Talk to {npc.displayName}?`
end

return DialogueState
