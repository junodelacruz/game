--!strict
-- The sword attack. Distances are in studs, angles in degrees, times in seconds. See docs/systems/attack.md.

return {
	remotes = {
		folder = "AttackRemotes", -- in ReplicatedStorage, created by the server
		attack = "Attack",
		charge = "Charge",
		dash = "Dash",
	},

	-- A client's clicks can arrive a little closer together than they were made
	cooldownSlack = 0.1,

	-- The four attacks of the combo; see ComboRules. chainAt is when the next attack can start. The times are frames
	-- of the 30 fps clips. step is how far the attack has moved the character forward by each time; it must be over
	-- by chainAt, or chaining would cut it short. It has to follow the feet in the attack's clip.
	combo = {
		hits = {
			{ -- diagonal, upper right to lower left
				clip = "rbxassetid://135136507416662",
				duration = 26 / 30,
				hitTime = 9 / 30,
				chainAt = 16 / 30,
				damage = 20,
				step = { { time = 4 / 30, distance = 0 }, { time = 10 / 30, distance = 2 } },
			},
			{ -- level, left to right, with hardly any step
				clip = "rbxassetid://108904588630730",
				duration = 26 / 30,
				hitTime = 9 / 30,
				chainAt = 16 / 30,
				damage = 20,
				step = { { time = 5 / 30, distance = 0 }, { time = 9 / 30, distance = 0.5 } },
			},
			{ -- two-handed, lower right to upper left
				clip = "rbxassetid://130439569838233",
				duration = 27 / 30,
				hitTime = 10 / 30,
				chainAt = 17 / 30,
				damage = 20,
				step = { { time = 1 / 30, distance = 0 }, { time = 8 / 30, distance = 2 } },
			},
			{ -- the last, a two-handed overhead cut straight down
				clip = "rbxassetid://127117862549744",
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

	-- The charged slash: keep the button down and the swing turns into a charge; letting go swings. The press still
	-- starts the normal attack at once, so a tap is as quick as ever. See docs/systems/attack.md.
	charge = {
		-- Held this long after a swing started, it becomes a charge. Longer than a tap, and shorter than the first
		-- SlashStart (6 frames) and every hitTime, with time left for the request to reach the server.
		holdTime = 0.17,
		fullTime = 1, -- from the press to a full charge
		damage = 50, -- of a full charge; letting go sooner does a normal attack's damage (combo.hits[1])
		-- A full charge does not stun. An enemy it reaches, unless mid-swing, cannot attack or guard this long
		recovery = 1.1,
		-- Held while charging (issue #122): the wind-up clip plays once and stops at holdTime, keeping that pose. It
		-- flicks the sword up as the charge is full.
		pose = { clip = "rbxassetid://84322741706612", holdTime = 1.1, fadeTime = 0.1 },
		-- Let go: a cut from the top right to the bottom left, then a lunging thrust
		release = {
			clip = "rbxassetid://99796618075329",
			fadeTime = 0.05,
			duration = 30 / 30, -- also how long until the next attack; nothing chains from it
			hitTime = 4 / 30, -- the first hit's
			recoverAt = 21 / 30, -- from here moving may cut it short
			step = {
				{ time = 0, distance = 0 },
				{ time = 6 / 30, distance = 3.5 },
				{ time = 10 / 30, distance = 3.5 },
				{ time = 15 / 30, distance = 11 },
			},
			-- The damage of a full charge, which the two add up to; a charge let go early does less, in the same
			-- proportion. marker is the clip's marker that starts the hit's effects, and effect says which attack of
			-- the combo lends its sound, glint and hit flash. slash names a shape in AttackVfx; none is the combo's.
			hits = {
				{
					time = 4 / 30,
					damage = 20,
					marker = "SlashStart",
					effect = 1,
					range = 12,
					halfAngle = 90,
					maxHeight = 4,
				},
				{
					time = 14 / 30,
					damage = 30,
					marker = "SlashStart2",
					effect = 4,
					slash = "thrust",
					range = 12,
					halfAngle = 90,
					maxHeight = 4,
				},
			},
		},
	},

	-- The dash swing: a click after running lunges forward and hits everything around. See docs/systems/attack.md.
	dash = {
		cooldown = 6, -- from the start of one to the start of the next
		-- The run it takes; see DashRules
		runTime = 1,
		minDistance = 10, -- studs covered in it
		minSpeed = 8, -- studs per second; every run is faster
		-- Only running forwards counts: within this many degrees of the facing. Forward diagonals (45) count, pure
		-- sideways (90) and backwards do not
		forwardHalfAngle = 55,
		angleSlack = 10, -- the server allows this much more, because facing and position arrive unevenly
		offGrace = 0.2, -- moving another way this long ends the run
		maxSpeed = 80, -- faster than a roll, so it can only be a teleport
		stopGrace = 0.3,
		sampleTime = 0.1, -- how often the position is looked at
		-- The server sees positions a little unevenly, so it asks for this much less
		runSlack = 0.35,
		distanceSlack = 6,

		-- A two-handed rising cut on a long lunge, then a full turn into a spin slash (issue #169)
		clip = "rbxassetid://124964730946675",
		fadeTime = 0.05,
		duration = 33 / 30,
		hitTime = 7 / 30, -- the first hit's
		recoverAt = 24 / 30, -- from here moving may cut it short
		step = {
			{ time = 3 / 30, distance = 0 },
			{ time = 9 / 30, distance = 8 },
			{ time = 11 / 30, distance = 8 },
			{ time = 19 / 30, distance = 12 },
		},
		-- As charge.release.hits. The first is in front, the spin all around. Neither stuns by itself; they fill the stagger meter.
		hits = {
			{
				time = 7 / 30,
				damage = 15,
				heavy = false,
				marker = "SlashStart",
				effect = 3,
				slash = "rising",
				range = 11,
				halfAngle = 90,
				maxHeight = 4,
			},
			{
				time = 18 / 30,
				damage = 20,
				heavy = false,
				marker = "SlashStart2",
				effect = 2,
				slash = "spin",
				range = 11,
				halfAngle = 180,
				maxHeight = 4,
			},
		},

		-- The words on the screen
		display = {
			width = 220,
			textSize = 20,
			barHeight = 4,
			fromBottom = 120, -- pixels up from the bottom of the screen
			color = { 255, 255, 255 }, -- red, green, blue
		},
	},

	-- The hit shape: a flat arc in front of the attacker, measured between root parts
	range = 9,
	halfAngle = 90, -- each side of the aim
	maxHeight = 4, -- up or down

	recoverFadeTime = 0.15, -- fading out when moving cuts the return to the idle short
	clipPriority = "Action2", -- an Enum.AnimationPriority name; above the draw and sheathe
	fadeInTime = 0.05,
	lateFadeInTime = 0.12, -- for attacks 2 to 4 once the last swing is back in the idle; see AttackLogic.fadeInTime
	fadeOutTime = 0.12,
	stepClearance = 0.1, -- the step stops this far from a wall or a dummy
}
