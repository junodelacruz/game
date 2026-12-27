--!strict
local SwordInputLogic = require("./SwordInputLogic")

return {
	["asks to draw a sheathed sword"] = function()
		assert(SwordInputLogic.request(false, false, false) == true, "expected draw")
	end,
	["asks to sheathe a drawn sword"] = function()
		assert(SwordInputLogic.request(true, false, false) == false, "expected sheathe")
	end,
	["does nothing while typing"] = function()
		assert(SwordInputLogic.request(false, true, false) == nil, "expected nothing")
		assert(SwordInputLogic.request(true, true, false) == nil, "expected nothing")
	end,
	["does nothing during dialogue"] = function()
		assert(SwordInputLogic.request(false, false, true) == nil, "expected nothing")
		assert(SwordInputLogic.request(true, false, true) == nil, "expected nothing")
	end,
	["does nothing without a sword"] = function()
		assert(SwordInputLogic.request(nil, false, false) == nil, "expected nothing")
	end,
}
