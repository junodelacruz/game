--!strict
-- The three cursor modes in combat, and what each allows. Plain values only, so it can be tested without Roblox.
-- locked: the character faces the camera. unlocked: it faces the way it moves. ui: the cursor is shown.

local CursorModeLogic = {}

export type Mode = "locked" | "unlocked" | "ui"
export type State = {
	mode: Mode,
	beforeUi: Mode, -- where the UI key goes back to
}

-- Also the state every time combat starts or ends
function CursorModeLogic.new(): State
	return { mode = "locked", beforeUi = "locked" }
end

-- Nothing happens in ui mode; only the UI key leaves it
function CursorModeLogic.pressUnlock(state: State): State
	if state.mode == "ui" then
		return state
	end
	return { mode = if state.mode == "locked" then "unlocked" else "locked", beforeUi = state.beforeUi }
end

function CursorModeLogic.pressUi(state: State): State
	if state.mode == "ui" then
		return { mode = state.beforeUi, beforeUi = state.beforeUi }
	end
	return { mode = "ui", beforeUi = state.mode }
end

-- The cursor is hidden, the mouse turns the camera and a left click attacks
function CursorModeLogic.locksMouse(mode: Mode): boolean
	return mode ~= "ui"
end

-- The character is aimed by the camera, and the dot shows it
function CursorModeLogic.aimsWithCamera(mode: Mode): boolean
	return mode == "locked"
end

return CursorModeLogic
