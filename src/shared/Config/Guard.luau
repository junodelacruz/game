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
	parryLate = 0.06,
	-- A blade is only shown as blocked by your own screen if you are this much further than its reach at most
	predictMargin = 0.5,
	minHold = 0.25, -- a tap keeps the guard up this long, so that it can still parry
	rearmTime = 0.5, -- a press sooner than this after the last one cannot parry, so mashing the key does not work
	halfAngle = 90, -- each side of the facing; a hit from farther round goes through
	parryStagger = 1.2, -- a parried enemy stands helpless this long

	-- A player whose blow an enemy parries is helpless this long; the attribute, on the player, is when it began, in
	-- Workspace:GetServerTimeNow() time
	enemyParry = { stagger = 0.8, attribute = "ParriedAt" },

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

	-- One-handed clips (issue #150), published under A6 Atelier. raise, block and parry end in the pose that hold loops,
	-- and every clip keys the whole body, which is why the character must stand still while they play.
	clips = {
		raise = "rbxassetid://97105515105512", -- 0.2 s, the sword up by 0.13 s, well inside parryWindow
		hold = "rbxassetid://100964534980572", -- 1.6 s, loops
		parry = "rbxassetid://70882801489713", -- 0.53 s, starts as the blade is parried
		block = "rbxassetid://94524339611509", -- 0.3 s, starts as the blade is blocked
		broken = "rbxassetid://122177827456041", -- 0.8 s, as long as meter.breakStagger
		holdPriority = "Action2", -- an Enum.AnimationPriority name; above the draw and sheathe
		overPriority = "Action3", -- the other four, over the hold
		fadeInTime = 0.05,
		fadeOutTime = 0.12,
	},

	-- What every client shows: the sparks of Config/GuardVfx or an attack's hit flash (flash), and the shake of the
	-- defender's camera. sound is the attack hit sound played while AttackSound has no guard sound for the outcome.
	feedback = {
		block = { sparks = true, flash = nil :: number?, sound = 2, shake = nil :: number? },
		parry = { sparks = true, flash = nil :: number?, sound = 4, shake = 1 :: number? },
		broken = { sparks = false, flash = 4 :: number?, sound = 1, shake = 1 :: number? },
	},
}
