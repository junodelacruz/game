--!strict
-- The first enemy: one readable sword swing that a player can step out of.
-- Distances are in studs, angles in degrees, times in seconds. See src/shared/Enemy/Types.
local Types = require("../../Enemy/Types")

local Swordsman: Types.EnemyDefinition = {
	id = "Swordsman",
	maxHealth = 100, -- a full player combo deals 95
	speed = 17, -- a player runs at 20
	leashDistance = 60,
	respawnDelay = 10,

	sight = {
		range = 35,
		halfAngle = 60,
		closeRange = 10,
	},

	attack = {
		startDistance = 6,
		-- Only a little more reach than startDistance: the server sees players slightly in the past, so a longer one
		-- would hit players who have already stepped out
		hit = { range = 7, halfAngle = 50, maxHeight = 4 },
		windUp = 0.6,
		duration = 1.1,
		pause = 1,
		damage = 15,
	},

	-- The player's own clips for now
	animations = {
		idle = "rbxassetid://111431297602380",
		run = "rbxassetid://85083067869174",
		attack = { clip = "rbxassetid://85422700110408", hitTime = 9 / 30 },
	},
}

return Swordsman
