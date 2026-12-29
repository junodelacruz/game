--!strict
-- How the client reads the combat mode. Plain values only, so it can be tested without Roblox.

local CombatModeLogic = {}

-- value is the Player's attribute, which is nil until the server's first value arrives
function CombatModeLogic.isInCombat(value: unknown): boolean
	return value == true
end

function CombatModeLogic.label(inCombat: boolean): string
	return if inCombat then "Mode: combat" else "Mode: noncombat"
end

return CombatModeLogic
