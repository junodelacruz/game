--!strict
local PlayModeLogic = require("./PlayModeLogic")

local function expect(result: PlayModeLogic.Result, camera: string, clickToMove: boolean, wasd: boolean, npcs: boolean)
	assert(result.camera == camera, `camera: {result.camera}`)
	assert(result.clickToMove == clickToMove, "wrong clickToMove")
	assert(result.wasd == wasd, "wrong wasd")
	assert(result.npcs == npcs, "wrong npcs")
end

return {
	["noncombat is top-down with click to move"] = function()
		expect(PlayModeLogic.decide(false, false, true), "topDown", true, false, true)
	end,
	["combat is third person with WASD and no NPCs"] = function()
		expect(PlayModeLogic.decide(true, false, true), "combat", false, true, false)
	end,
	["a conversation takes the camera and movement"] = function()
		expect(PlayModeLogic.decide(false, true, true), "dialogue", false, false, true)
	end,
	["a conversation still closing in combat does not move"] = function()
		expect(PlayModeLogic.decide(true, true, true), "dialogue", false, false, false)
	end,
	["touch and gamepad players keep the noncombat controls"] = function()
		expect(PlayModeLogic.decide(true, false, false), "topDown", true, false, true)
	end,
}
