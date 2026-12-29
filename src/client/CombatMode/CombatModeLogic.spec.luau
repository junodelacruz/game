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
	["names each mode"] = function()
		assert(CombatModeLogic.label(true) == "Mode: combat", "wrong combat label")
		assert(CombatModeLogic.label(false) == "Mode: noncombat", "wrong noncombat label")
	end,
}
