--!strict
-- The finisher (issue #167): a special move that ends a fight. Distances in studs, angles in degrees, times in seconds
-- from its start. See docs/systems/finisher.md.

return {
	remotes = { folder = "FinisherRemotes", finisher = "Finisher" }, -- in ReplicatedStorage, created by the server
	key = "G", -- an Enum.KeyCode name

	-- When an enemy may be finished: "stagger", while its full stagger meter (or broken guard) holds it helpless, or
	-- "lowHealth", while its health is at most lowHealthShare of its maximum
	trigger = "stagger",
	lowHealthShare = 0.25,

	range = 8, -- between root parts, to start one
	rangeSlack = 2, -- the server allows this much more, because positions arrive late
	maxHeight = 4,

	distance = 4.2, -- the attacker stands this far in front of the enemy; the clips are made for it
	duration = 1.5, -- the attacker is locked, and safe from enemies, this long
	hitTime = 16 / 30, -- the blade arrives: impact frames, effects
	pullTime = 30 / 30, -- it comes out
	defeatTime = 41 / 30, -- the enemy falls apart

	-- The draft clips are not approved or published yet (assets/animation/drafts/make_finisher_v1.py). "" plays a
	-- placeholder: the combo's thrust for the player, the enemy's stagger for the enemy.
	clips = {
		player = "",
		enemy = "",
		priority = "Action4", -- an Enum.AnimationPriority name
		fadeTime = 0.08,
	},

	-- Not approved yet (assets/sounds/finisher). "" plays the combo finisher's hit sound at hitTime.
	sounds = { hit = "", pull = "", volume = 1 },

	-- On the enemy model. openUntil and startedAt are in Workspace:GetServerTimeNow() time.
	openAttribute = "EnemyFinisherUntil",
	startedAttribute = "EnemyFinisherStartedAt",
	byAttribute = "EnemyFinisherBy", -- the UserId of the attacker

	cue = {
		label = "FINISH",
		height = 4.2, -- studs above the enemy's root
		size = 34, -- pixels
		ink = { 16, 13, 18 }, -- the outline color of docs/art-style.md
		paper = { 238, 232, 218 },
		accent = { 176, 36, 32 },
	},

	-- The shot, on the attacker's own screen only: low, beside and behind their right shoulder
	camera = {
		side = 7.5,
		back = 4.5,
		height = 2.2,
		focus = 0.55, -- the share of the way from the attacker to the enemy it looks at
		focusHeight = 0.9,
		fieldOfView = 40,
		push = 0.12, -- how much of the way it moves in over the duration
	},

	-- Impact frames: a short freeze in two inked tones on the killing blow, shown once. Each holds for time, then the
	-- picture eases back over fade. Fewer than three changes of brightness a second, so that it does not flash.
	impact = {
		frames = {
			{ tone = "paper", time = 0.12 }, -- black figures on paper
			{ tone = "ink", time = 0.16 }, -- white figures on ink
		},
		fade = 0.25,
		tones = {
			paper = { brightness = 0.35, contrast = 0.5, tint = { 250, 243, 226 }, figure = { 16, 13, 18 } },
			ink = { brightness = -0.45, contrast = 0.6, tint = { 226, 224, 235 }, figure = { 238, 232, 218 } },
		},
		slash = { color = { 176, 36, 32 }, thickness = 10, angle = -24 }, -- the red cut across the screen
	},
}
