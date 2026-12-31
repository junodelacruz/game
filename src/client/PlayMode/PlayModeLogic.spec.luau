--!strict
local PlayModeLogic = require("./PlayModeLogic")

local function expect(result: PlayModeLogic.Result, camera: string, clickToMove: boolean, wasd: boolean, talkBy: string)
	assert(result.camera == camera, `camera: {result.camera}`)
	assert(result.clickToMove == clickToMove, "wrong clickToMove")
	assert(result.wasd == wasd, "wrong wasd")
	assert(result.talkBy == talkBy, "wrong talkBy")
end

return {
	["noncombat is top-down with click to move"] = function()
		expect(PlayModeLogic.decide(false, false, true), "topDown", true, false, "click")
	end,
	["combat is third person with WASD and talks by key"] = function()
		expect(PlayModeLogic.decide(true, false, true), "combat", false, true, "key")
	end,
	["a conversation takes the camera and movement"] = function()
		expect(PlayModeLogic.decide(false, true, true), "dialogue", false, false, "click")
	end,
	["a conversation still closing in combat does not move"] = function()
		expect(PlayModeLogic.decide(true, true, true), "dialogue", false, false, "key")
	end,
	["touch and gamepad players keep the noncombat controls"] = function()
		expect(PlayModeLogic.decide(true, false, false), "topDown", true, false, "click")
	end,
	["the combat view is held through a conversation"] = function()
		assert(PlayModeLogic.decide(true, true, true).combat, "held in combat")
		assert(not PlayModeLogic.decide(false, true, true).combat, "dropped out of combat")
		assert(not PlayModeLogic.decide(true, false, false).combat, "touch has no combat view")
	end,
}
