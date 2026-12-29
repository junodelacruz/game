--!strict
-- How the client reads the combat mode. Plain values only, so it can be tested without Roblox.

local CombatModeLogic = {}

-- value is the Player's attribute, which is nil until the server's first value arrives
function CombatModeLogic.isInCombat(value: unknown): boolean
	return value == true
end

-- What to show on screen, or nil for nothing. leaveAt is when combat will end, or nil while not leaving.
function CombatModeLogic.label(inCombat: boolean, leaveAt: number?, now: number, leaveDelay: number): string?
	if not inCombat then
		return nil
	end
	if not leaveAt then
		return "IN COMBAT"
	end
	-- Clamped because the client's idea of server time is slightly off, and the mode arrives after a delay
	local seconds = math.clamp(math.ceil(leaveAt - now), 1, math.ceil(leaveDelay))
	return `LEAVING COMBAT - {seconds}`
end

return CombatModeLogic
