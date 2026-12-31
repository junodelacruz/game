--!strict
-- The sounds of the sword attacks, one swing and one hit for each attack of the combo, of the dodge roll and of the guard. Distances in studs, times in
-- seconds. Style: docs/sound-style.md. The files are built by assets/sounds/attack/build_attack_sounds.py, and
-- the roll's by assets/sounds/dodge/build_dodge_sounds.py.

return {
	-- An empty id is silent
	swings = {
		assets = {
			"rbxassetid://103335256594590",
			"rbxassetid://108878946299833",
			"rbxassetid://107215361837408",
			"rbxassetid://99310968969152",
		},
		volume = 0.5, -- quieter than a hit, so that a miss feels lighter
	},
	hits = {
		assets = {
			"rbxassetid://91639352148105",
			"rbxassetid://121297955835923",
			"rbxassetid://110788695987237",
			"rbxassetid://126938301783271",
		},
		volume = 0.8,
	},

	-- One sound for the whole roll, timed to its clip
	rolls = {
		assets = { "rbxassetid://134545042884286" },
		volume = 0.4,
	},

	-- A blocked and a parried hit, one of the variants at random: block2 and parry3, built by
	-- assets/sounds/guard/build_guard_sounds.py. With no id, GuardVfx plays an attack's hit sound.
	blocks = {
		assets = { "rbxassetid://140397923151705" },
		volume = 0.8,
	},
	parries = {
		assets = { "rbxassetid://78464833634606" },
		volume = 1,
	},

	-- A player or an enemy is stunned: a low thump and a whoosh, one variant at random. Built by
	-- assets/sounds/stun/build_stun_sounds.py; silent until one is approved and uploaded
	stuns = {
		assets = { "" },
		volume = 1,
	},

	fullVolumeDistance = 15, -- from the camera; it follows the character from about this far
	maxDistance = 120, -- silent from here on

	maxVoices = 4, -- how many times one sound can overlap itself, with several players fighting
	voiceTime = 1.1, -- how long a voice is busy: the longest sound
	cutTime = 0.05, -- how fast a swing fades out when its enemy is defeated
}
