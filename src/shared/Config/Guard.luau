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
	minHold = 0.15, -- a tap keeps the guard up this long, so that it can still parry
	rearmTime = 0.5, -- a press sooner than this after the last one cannot parry, so mashing the key does not work
	halfAngle = 90, -- each side of the facing; a hit from farther round goes through
	-- A parried enemy cannot attack or guard this long. Not a stun: a chance to hit back, and its stagger meter fills
	parryRecovery = 1.1,

	-- A player whose blow an enemy parries cannot attack this long, but can still move, roll and guard. The attribute,
	-- on the player, is when it began, in Workspace:GetServerTimeNow() time
	enemyParry = { recovery = 0.8, attribute = "ParriedAt" },

	-- The stagger meter (issue #175): starts empty, filled by blows taken and blocked; full, a stun. See
	-- server/Combat/StaggerMeter. The swordsman has its own, in its type's file.
	stagger = {
		max = 100,
		hitCost = 1.2, -- per point of damage taken: a slash 18
		blockCost = 1, -- per point of damage blocked: a slash 15, the heavy thrust 30
		parryRelief = 25, -- a parry takes this much off
		parriedFill = 45, -- added when an enemy parries the player's blow
		drain = 30, -- per second
		drainDelay = 1, -- after the latest blow
		stunTime = 2,
		breakCooldown = 3, -- the guard stays down this long after a blocked blow filled the meter
		-- Attributes on the player, set by the server
		valueAttribute = "StaggerMeter",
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

	-- One-handed clips (issues #150 and #216), published under A6 Atelier. raise, block and parry end in the pose that hold loops,
	-- and every clip keys the whole body, which is why the character must stand still while they play.
	clips = {
		raise = "rbxassetid://85416860255095", -- 0.2 s, the sword up by 0.13 s, well inside parryWindow
		hold = "rbxassetid://91066588665005", -- 1.6 s, loops
		parry = "rbxassetid://97645746314105", -- 0.53 s, starts as the blade is parried
		block = "rbxassetid://83143650898061", -- 0.3 s, starts as the blade is blocked
		broken = "rbxassetid://84628171413448",
		brokenLength = 2, -- seconds; the broken clip, made as long as stagger.stunTime and stretched if that changes
		holdPriority = "Action2", -- an Enum.AnimationPriority name; above the draw and sheathe
		overPriority = "Action3", -- the other four, over the hold
		fadeInTime = 0.02,
		raiseSpeed = 1.5, -- the raise clip plays this much faster, the sword up by 0.09 s
		fadeOutTime = 0.06,
	},

	-- What every client shows: the sparks of Config/GuardVfx or an attack's hit flash (flash). punch is the shake and
	-- screen warp (Config/CameraShake, Config/ScreenPunch) of the player who is in it. sound is the attack hit sound played while AttackSound has no guard sound for the outcome.
	feedback = {
		block = { sparks = true, flash = nil :: number?, sound = 2, punch = "block" },
		parry = { sparks = true, flash = nil :: number?, sound = 4, punch = "parry" },
		broken = { sparks = false, flash = 4 :: number?, sound = 1, punch = "stagger" },
	},
}
