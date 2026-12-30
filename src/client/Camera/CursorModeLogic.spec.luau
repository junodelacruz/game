--!strict
local CursorModeLogic = require("./CursorModeLogic")

local new, unlock, ui = CursorModeLogic.new, CursorModeLogic.pressUnlock, CursorModeLogic.pressUi

local function expect(state: CursorModeLogic.State, mode: CursorModeLogic.Mode)
	assert(state.mode == mode, `{state.mode}, expected {mode}`)
end

return {
	["starts locked"] = function()
		expect(new(), "locked")
	end,
	["the unlock key switches between locked and unlocked"] = function()
		expect(unlock(new()), "unlocked")
		expect(unlock(unlock(new())), "locked")
	end,
	["the UI key goes back to the mode it was pressed in"] = function()
		expect(ui(new()), "ui")
		expect(ui(ui(new())), "locked")
		expect(ui(ui(unlock(new()))), "unlocked")
	end,
	["the unlock key does nothing in ui mode"] = function()
		expect(unlock(ui(new())), "ui")
		expect(ui(unlock(ui(unlock(new())))), "unlocked")
	end,
	["each mode allows its own things"] = function()
		local modes: { { any } } = {
			-- mode, locks the mouse, aims with the camera
			{ "locked", true, true },
			{ "unlocked", true, false },
			{ "ui", false, false },
		}
		for _, row in modes do
			assert(CursorModeLogic.locksMouse(row[1]) == row[2], `locksMouse in {row[1]}`)
			assert(CursorModeLogic.aimsWithCamera(row[1]) == row[3], `aimsWithCamera in {row[1]}`)
		end
	end,
}
