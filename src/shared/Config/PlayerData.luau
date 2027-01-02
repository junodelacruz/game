--!strict
-- Saved progress. See docs/systems/saving.md.

return {
	storeName = "PlayerData", -- changing this leaves all saved progress behind
	keyPrefix = "User_", -- followed by the user ID, for right-to-be-forgotten requests

	-- What a new player starts with. Fields added here are filled into older saves.
	defaults = {
		level = 1,
		upgrades = {},
		quests = {},
	},

	autoSaveInterval = 120, -- seconds; each save also renews the session lock
	lockTimeout = 600, -- seconds without a save before another server may take over; well above autoSaveInterval
	loadDelays = { 1, 2, 4, 8, 16 }, -- waits between load attempts, long enough for the last server to finish saving
	saveDelays = { 1, 2, 4 }, -- waits between save attempts, short enough to fit in a shutdown
	shutdownTimeout = 25, -- seconds to wait for saves at shutdown; Roblox allows 30
}
