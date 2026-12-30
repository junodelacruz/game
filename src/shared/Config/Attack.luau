--!strict
-- The sword attack. Distances are in studs, angles in degrees, times in seconds. See docs/systems/attack.md.

-- Stands in for the attacks that do not have their own clip yet (#50)
local STAND_IN = "rbxassetid://74364268334381"

return {
	remotes = {
		folder = "AttackRemotes", -- in ReplicatedStorage, created by the server
		attack = "Attack",
	},

	-- A client's clicks can arrive a little closer together than they were made
	cooldownSlack = 0.1,

	-- The four attacks of the combo; see ComboRules. chainAt is when the next attack can start. The times are frames
	-- of the 30 fps clips. step is how far the attack has moved the character forward by each time; it must be over
	-- by chainAt, or chaining would cut it short. It has to follow the feet in the attack's clip.
	combo = {
		hits = {
			{ -- diagonal, upper right to lower left
				clip = "rbxassetid://124442857898949",
				duration = 26 / 30,
				hitTime = 11 / 30,
				chainAt = 16 / 30,
				damage = 20,
				step = { { time = 7 / 30, distance = 0 }, { time = 15 / 30, distance = 2 } },
			},
			{ -- low backhand, left to right
				clip = STAND_IN,
				duration = 0.8,
				hitTime = 7 / 30,
				chainAt = 14 / 30,
				damage = 20,
				step = { { time = 3 / 30, distance = 0 }, { time = 11 / 30, distance = 2 } },
			},
			{ -- lower right to upper left
				clip = STAND_IN,
				duration = 0.8,
				hitTime = 7 / 30,
				chainAt = 14 / 30,
				damage = 20,
				step = { { time = 3 / 30, distance = 0 }, { time = 11 / 30, distance = 2 } },
			},
			{ -- the finisher, a thrust
				clip = STAND_IN,
				duration = 32 / 30,
				hitTime = 13 / 30,
				damage = 35,
				step = { { time = 7 / 30, distance = 0 }, { time = 15 / 30, distance = 3 } },
			},
		},
		resetDelay = 0.4, -- after a swing ends, how long the next click still continues the combo
		lateSlack = 0.15, -- a request to continue can reach the server this late; cooldownSlack is for early ones
	},

	-- The hit shape: a flat arc in front of the attacker, measured between root parts
	range = 7,
	halfAngle = 60, -- each side of the aim
	maxHeight = 4, -- up or down

	clipPriority = "Action2", -- an Enum.AnimationPriority name; above the draw and sheathe
	fadeInTime = 0.05,
	fadeOutTime = 0.12,
	stepClearance = 0.1, -- the step stops this far from a wall or a dummy
}
