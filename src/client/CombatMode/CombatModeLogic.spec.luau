--!strict
local CombatModeLogic = require("./CombatModeLogic")

return {
	["is in combat when the server says so"] = function()
		assert(CombatModeLogic.isInCombat(true) == true, "expected combat")
		assert(CombatModeLogic.isInCombat(false) == false, "expected noncombat")
	end,
	["is not in combat before the server's first value"] = function()
		assert(CombatModeLogic.isInCombat(nil) == false, "expected noncombat")
	end,
	["shows nothing out of combat"] = function()
		assert(CombatModeLogic.label(false, nil, 10, 3) == nil, "expected nothing")
	end,
	["says when in combat"] = function()
		assert(CombatModeLogic.label(true, nil, 10, 3) == "IN COMBAT", "wrong label")
	end,
	["counts down while leaving"] = function()
		assert(CombatModeLogic.label(true, 13, 10, 3) == "LEAVING COMBAT - 3", "expected 3")
		assert(CombatModeLogic.label(true, 13, 11.5, 3) == "LEAVING COMBAT - 2", "expected 2")
		assert(CombatModeLogic.label(true, 13, 12.5, 3) == "LEAVING COMBAT - 1", "expected 1")
	end,
	["keeps the count between 1 and the delay"] = function()
		assert(CombatModeLogic.label(true, 13, 9.8, 3) == "LEAVING COMBAT - 3", "expected 3")
		assert(CombatModeLogic.label(true, 13, 13.2, 3) == "LEAVING COMBAT - 1", "expected 1")
	end,
}
