--!strict
-- Combat mode. See docs/systems/combat-mode.md.

return {
	areaTag = "CombatArea", -- put on each block Part in Workspace that starts combat
	leaveDelay = 3, -- seconds outside every area before combat ends
	checkInterval = 0.1, -- seconds between the server's checks of where players are
	combatAttribute = "InCombatMode", -- boolean on the Player, set by the server
	-- number on the Player: when combat will end, in Workspace:GetServerTimeNow() time. nil when not leaving
	leaveAtAttribute = "CombatLeaveAt",
}
