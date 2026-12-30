--!strict
local VoiceLogic = require("./VoiceLogic")

return {
	["a free voice is reused"] = function()
		assert(VoiceLogic.choose({ 9.5, 8 }, 10, 1, 4) == 2, "expected 2")
	end,
	["the first play makes a voice"] = function()
		assert(VoiceLogic.choose({}, 10, 1, 4) == 1, "expected 1")
	end,
	["a new voice when all are busy"] = function()
		assert(VoiceLogic.choose({ 9.5, 9.8 }, 10, 1, 4) == 3, "expected 3")
	end,
	["the oldest gives way at the limit"] = function()
		assert(VoiceLogic.choose({ 9.6, 9.3, 9.8 }, 10, 1, 3) == 2, "expected 2")
	end,
}
