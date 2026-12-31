--!strict
-- Guard and parry. Times in seconds, angles in degrees. See docs/systems/guard.md.

return {
	remotes = {
		folder = "GuardRemotes", -- in ReplicatedStorage, created by the server
		guard = "Guard",
		result = "GuardResult",
	},

	key = "F", -- an Enum.KeyCode name; hold to guard

	parryWindow = 0.2, -- a hit this soon after the press is parried, later ones are only blocked
	-- A new press up to this long after the blade arrives still parries. A blow is judged this much later for it.
	parryLate = 0.1,
	-- A blade is only shown as blocked by your own screen if you are this much further than its reach at most
	predictMargin = 0.5,
	minHold = 0.25, -- a tap keeps the guard up this long, so that it can still parry
	rearmTime = 0.5, -- a press sooner than this after the last one cannot parry, so mashing the key does not work
	halfAngle = 90, -- each side of the facing; a hit from farther round goes through
	parryStagger = 1.2, -- a parried enemy stands helpless this long

	-- The guard meter, so that a guard cannot be held forever; see GuardMeter
	meter = {
		max = 100,
		holdDrain = 8, -- per second guarding: 12.5 s from full
		blockCost = 1.5, -- per point of damage blocked: a slash costs 22.5, the heavy thrust 45
		parryRestore = 25,
		regen = 25, -- per second while not guarding
		regenDelay = 1,
		breakStagger = 0.8,
		breakCooldown = 3, -- from the break
		-- Attributes on the player, set by the server
		valueAttribute = "GuardMeter",
		brokenAtAttribute = "GuardBrokenAt", -- in Workspace:GetServerTimeNow() time
	},

	-- Temporary bar, built in code until the HUD (#77)
	bar = {
		width = 220,
		height = 8,
		fromBottom = 96, -- pixels up from the bottom of the screen
		color = { 230, 230, 230 },
		brokenColor = { 220, 80, 60 },
	},

	-- A draft pose until the guard clip of issue #115 is published: the third attack's clip, held just after its hit
	pose = {
		clip = "rbxassetid://74925344728958",
		time = 11 / 30, -- where in the clip it stops
		priority = "Action2", -- an Enum.AnimationPriority name; above the draw and sheathe, below the roll
		fadeInTime = 0.05,
		fadeOutTime = 0.12,
	},

	-- What every client shows: which attack's flash (effect) and hit sound, and the shake of the defender's camera
	feedback = {
		block = { effect = 2, sound = 2, shake = nil :: number? },
		parry = { effect = 4, sound = 4, shake = 1 :: number? },
		broken = { effect = 4, sound = 1, shake = 1 :: number? },
	},
}
