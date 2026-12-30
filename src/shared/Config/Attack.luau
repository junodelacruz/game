--!strict
-- The sword attack. Distances are in studs, angles in degrees, times in seconds. See docs/systems/attack.md.

return {
	remotes = {
		folder = "AttackRemotes", -- in ReplicatedStorage, created by the server
		attack = "Attack",
	},

	duration = 0.8, -- one swing; no new attack until it is over
	hitTime = 0.3, -- from the click to the moment the hit is decided
	-- A client's clicks can arrive a little closer together than they were made
	cooldownSlack = 0.1,
	damage = 20,

	-- The four attacks of the combo; see ComboRules. Not used in game yet: issue #50 moves the server and then the
	-- client onto it, and removes duration, hitTime and damage above.
	-- chainAt is when the next attack can start. The times are frames of the 30 fps clips.
	combo = {
		hits = {
			{ duration = 0.8, hitTime = 0.3, chainAt = 14 / 30, damage = 20 }, -- diagonal, upper right to lower left
			{ duration = 0.8, hitTime = 7 / 30, chainAt = 14 / 30, damage = 20 }, -- low backhand, left to right
			{ duration = 0.8, hitTime = 7 / 30, chainAt = 14 / 30, damage = 20 }, -- lower right to upper left
			{ duration = 32 / 30, hitTime = 13 / 30, damage = 35 }, -- the finisher, a thrust
		},
		resetDelay = 0.4, -- after a swing ends, how long the next click still continues the combo
		lateSlack = 0.15, -- a request to continue can reach the server this late; cooldownSlack is for early ones
	},

	-- The hit shape: a flat arc in front of the attacker, measured between root parts
	range = 7,
	halfAngle = 60, -- each side of the aim
	maxHeight = 4, -- up or down

	-- Both clips are the same slash with the same timing, duration long, so one can take over from the other
	clips = {
		stand = "rbxassetid://74364268334381", -- the whole body, with a step
		run = "rbxassetid://99156996817801", -- chest, head and arms, over the running legs
	},
	clipPriority = "Action2", -- an Enum.AnimationPriority name; above the draw and sheathe
	fadeInTime = 0.05,
	switchFadeTime = 0.12, -- standing to running, when the player starts to move mid-swing
	fadeOutTime = 0.12,

	-- How far the standing swing has moved the character forward by each time. It follows the feet in the clip:
	-- changing one without the other makes the planted foot slide.
	step = {
		{ time = 6 / 30, distance = 0 },
		{ time = 9 / 30, distance = 0.62 }, -- the right foot lunges
		{ time = 14 / 30, distance = 0.62 },
		{ time = 21 / 30, distance = 1.24 }, -- the left foot closes the stance
	},
	stepClearance = 0.1, -- the step stops this far from a wall or a dummy
	movingSpeed = 0.75, -- a click while faster than this plays the running clip
}
