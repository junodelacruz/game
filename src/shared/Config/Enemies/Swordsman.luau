--!strict
-- The first enemy: a swordsman with three attacks that lunges at its target.
-- Distances are in studs, angles in degrees, times in seconds. See src/shared/Enemy/Types.
local Types = require("../../Enemy/Types")

local Swordsman: Types.EnemyDefinition = {
	id = "Swordsman",
	maxHealth = 200, -- two full player combos and more: it is meant to outlast a player
	speed = 17, -- a player runs at 20
	leashDistance = 120,
	respawnDelay = 10,

	sight = {
		range = 35,
		halfAngle = 60,
		closeRange = 10,
	},

	swing = {
		startDistance = 6,
		holdMax = 0.35,
		-- Short, so that the opening after an attack is one hit, or two (issue #161)
		pause = { min = 0.1, max = 0.5 },
		lockTime = 0.2,
		lungeTime = 0.35,
		-- Its lunge is over this long before the blade: clients see the body a little late (issue #163)
		lungeSettle = 0.08,
		-- One frame more than from the clips' SlashStart to their hit, so the held pose stays short of the marker
		strikeTime = 4 / 30,
		stopDistance = 4,
		-- A swing is announced this long before it starts, so that a client hearing of it late still shows all of its
		-- wind-up, not a compressed one
		lead = 0.1,
		-- A swing that follows another in a combo: it starts link after the last hit, so hits come 0.7 to 0.75 s apart.
		-- That is time for one hit of the player's in between, and more than the guard's rearmTime, so each can be parried
		followUp = { link = 0.2, windUp = 0.4, holdMax = 0.05, lunge = 5 },
		-- Hit within window after a swing, it answers at once with the quick slash and is not flinched meanwhile
		counter = { attack = 1, windUp = 0.4, window = 1.5 },
	},

	-- How it moves while it fights (issue #164): it circles just outside its reach and waits for an opening, and after
	-- patience it attacks anyway
	footwork = {
		engageRange = 16,
		radius = 8,
		band = 2,
		retreatRadius = 11,
		retreatTime = 1.1,
		waitRadius = 12, -- while another enemy has the turn: out of reach, but near enough to take over
		speed = 0.5, -- 8.5 studs per second; a player strafes at 17
		acceleration = 5,
		switch = { min = 1.2, max = 3 },
		patience = { min = 1.5, max = 3.5 },
		-- Stare-offs: at most 1.2 + 2.5 s, then it attacks
		stareChance = 0.35,
		stareAfter = { min = 0.4, max = 1.2 },
		stareTime = { min = 1.2, max = 2.5 },
		stareBreakRange = 5.5,
		stareAnswer = 0.6,
		stareParryChance = 0.3,
		whiff = { from = 0.3, to = 0.9 },
		afterRoll = { from = 0.3, to = 1 },
		heldGuard = 0.6,
	},

	-- Its guard (issue #165): against a swing it sees coming and does not roll from, it parries or blocks. parryChance
	-- and blockChance are of all swings, and with dodge.chance they make 1 (issue #203)
	guard = {
		parryChance = 0.12,
		blockChance = 0.38,
		reaction = 0.12, -- the player's blade arrives 0.3 s after the click
		holdTime = 0.9, -- long enough for the next hit of a combo
		cooldown = 0,
		parryWindow = 0.2,
		halfAngle = 70,
		range = 11,
		restAfterSwing = 0.4,
		breakCooldown = 5, -- down this long after a blocked blow filled the stagger meter
	},

	-- Its dodge: from half the swings it rolls sideways or back instead of guarding, with the player's roll clip
	dodge = {
		chance = 0.5,
		range = 16, -- the dash swing is begun from farther than a normal attack
		halfAngle = 90,
		reaction = 0.1, -- the player's blade arrives 0.13 to 0.3 s after the click
		duration = 0.5, -- as long as the roll clip
		protect = 0.3, -- short, so that the second hit of a dash or charged swing can still reach it
		cooldown = 0.5, -- no longer than the roll, so that the next swing can be rolled from too
		distance = 9,
		backChance = 0.3,
		startSpeed = 1.5,
	},

	-- Its stagger meter (issue #175): starts empty, filled by blows taken and blocked; full, a stun, also mid-swing
	stagger = {
		max = 100,
		hitCost = 0.75, -- a combo hit 15, the finisher 26: about two combos fill it
		blockCost = 0.75,
		parryRelief = 0,
		parriedFill = 30, -- its blow was parried
		chargedFill = 50, -- a full charged hit
		drain = 20,
		drainDelay = 2,
		stunTime = 2,
	},

	-- What it answers a guard held too long with: the heavy thrust, which breaks it, or the red sweep
	guardPunish = { { 3 }, { 6 } },

	-- Each has two clips, made in assets/animation/swordsman: clip for the upper body, and legs, which wait while it still
	-- runs in. The reach is short, because the server sees players slightly in the past; the lunge is what stops them
	-- walking away.
	attacks = {
		{ -- quick diagonal slash
			clip = "rbxassetid://84034720817965",
			legs = "rbxassetid://140434253589871",
			effect = 1,
			hitTime = 15 / 30,
			windUp = 0.5,
			recovery = 0.4,
			damage = 15,
			hit = { range = 7, halfAngle = 50, maxHeight = 4 },
			lunge = 8,
			flinchable = true,
		},
		{ -- wide level sweep
			clip = "rbxassetid://108678814104359",
			legs = "rbxassetid://114190941617113",
			effect = 2,
			hitTime = 20 / 30,
			windUp = 0.65,
			recovery = 0.4,
			damage = 15,
			hit = { range = 7, halfAngle = 80, maxHeight = 4 },
			lunge = 5,
			flinchable = true,
		},
		{ -- heavy thrust
			clip = "rbxassetid://130294593163621",
			legs = "rbxassetid://78009952407326",
			effect = 4,
			slash = "thrust",
			hitTime = 26 / 30,
			windUp = 0.85,
			recovery = 0.65,
			damage = 30,
			hit = { range = 7, halfAngle = 30, maxHeight = 4 },
			lunge = 10,
			flinchable = false,
			breaksGuard = true, -- blocked, it breaks the guard; a parry or a roll still answers it
		},
		-- From here on: the variation of issue #154, used through variedCombos. Each has a clip of its own, whose hit is at
		-- about its windUp, so it plays at normal speed.
		{ -- fast cut
			clip = "rbxassetid://110811878747918",
			legs = "rbxassetid://140326538310981",
			effect = 1,
			hitTime = 12 / 30,
			windUp = 0.4,
			holdMax = 0.05,
			recovery = 0.4,
			damage = 10,
			hit = { range = 7, halfAngle = 50, maxHeight = 4 },
			lunge = 8,
			flinchable = true,
		},
		{ -- delayed cut: raised long, to catch an early answer
			clip = "rbxassetid://133810905351996",
			legs = "rbxassetid://138584555346722",
			effect = 1,
			slash = "overhead",
			hitTime = 33 / 30,
			windUp = 1.1,
			holdMax = 0.1,
			recovery = 0.5,
			damage = 20,
			hit = { range = 7, halfAngle = 50, maxHeight = 4 },
			lunge = 8,
			flinchable = true,
		},
		{ -- red sweep: goes through a guard
			clip = "rbxassetid://113748390488864",
			legs = "rbxassetid://120185099730668",
			effect = 2,
			slash = "sweepLeft",
			kind = "unblockable",
			hitTime = 27 / 30,
			windUp = 0.9,
			holdMax = 0.1,
			recovery = 0.6,
			damage = 25,
			hit = { range = 7, halfAngle = 80, maxHeight = 4 },
			lunge = 10,
			flinchable = false,
		},
		{ -- blue thrust: follows a roll
			clip = "rbxassetid://116447788684086",
			legs = "rbxassetid://128252445597962",
			effect = 4,
			slash = "thrust",
			kind = "undodgeable",
			hitTime = 20 / 30,
			windUp = 0.65,
			holdMax = 0.05,
			lockTime = 0.14, -- it turns after its target almost until the blade moves
			catchRange = 18,
			catchTime = 0.8,
			-- It dashes after a caught roll until the damage shows: at most Dodge lateWait plus Guard parryLate
			catchFollow = 0.21,
			recovery = 0.6,
			damage = 20,
			hit = { range = 7, halfAngle = 30, maxHeight = 4 },
			lunge = 12,
			flinchable = false,
		},
	},

	-- What it does when it attacks: one of these is picked at random, each a list of attacks in order. Listing one twice
	-- makes it twice as likely. A combo's follow-ups are normal attacks, so that each can be rolled, blocked or parried.
	-- The single swings come first; comboAttacks in Config/Enemy leaves out the rest.
	combos = { { 1 }, { 1 }, { 2 }, { 3 }, { 1, 2 }, { 2, 1 } },
	variedCombos = {
		{ 1 },
		{ 2 },
		{ 3 },
		{ 3 },
		{ 4 },
		{ 5 },
		{ 6 },
		{ 6 },
		{ 7 },
		{ 7 },
		{ 1, 2 },
		{ 2, 1 },
		{ 4, 2 },
		{ 1, 2, 3 },
	},

	flinch = { duration = 0.3, immunity = 2 },

	animations = {
		idle = "rbxassetid://111431297602380",
		run = "rbxassetid://85083067869174",
	},
}

return Swordsman
