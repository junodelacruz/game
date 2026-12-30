--!strict
-- The sword attack. Distances are in studs, angles in degrees, times in seconds. See docs/systems/attack.md.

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
				clip = "rbxassetid://85422700110408",
				duration = 26 / 30,
				hitTime = 9 / 30,
				chainAt = 16 / 30,
				damage = 20,
				step = { { time = 4 / 30, distance = 0 }, { time = 10 / 30, distance = 2 } },
			},
			{ -- level, left to right, with hardly any step
				clip = "rbxassetid://91039899268038",
				duration = 26 / 30,
				hitTime = 9 / 30,
				chainAt = 16 / 30,
				damage = 20,
				step = { { time = 5 / 30, distance = 0 }, { time = 9 / 30, distance = 0.5 } },
			},
			{ -- two-handed, lower right to upper left
				clip = "rbxassetid://74925344728958",
				duration = 27 / 30,
				hitTime = 10 / 30,
				chainAt = 17 / 30,
				damage = 20,
				step = { { time = 1 / 30, distance = 0 }, { time = 8 / 30, distance = 2 } },
			},
			{ -- the finisher, a lunging two-handed thrust
				clip = "rbxassetid://128438980939180",
				duration = 32 / 30,
				hitTime = 11 / 30,
				damage = 35,
				recoverAt = 21 / 30, -- nothing chains from it, so it says itself when moving may cut it short
				step = { { time = 5 / 30, distance = 0 }, { time = 12 / 30, distance = 3 } },
			},
		},
		resetDelay = 0.4, -- after a swing ends, how long the next click still continues the combo
		lateSlack = 0.15, -- a request to continue can reach the server this late; cooldownSlack is for early ones
	},

	-- The hit shape: a flat arc in front of the attacker, measured between root parts
	range = 7,
	halfAngle = 60, -- each side of the aim
	maxHeight = 4, -- up or down

	recoverFadeTime = 0.15, -- fading out when moving cuts the return to the idle short
	clipPriority = "Action2", -- an Enum.AnimationPriority name; above the draw and sheathe
	fadeInTime = 0.05,
	lateFadeInTime = 0.12, -- for attacks 2 to 4 once the last swing is back in the idle; see AttackLogic.fadeInTime
	fadeOutTime = 0.12,
	stepClearance = 0.1, -- the step stops this far from a wall or a dummy
}
