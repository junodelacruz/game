--!strict
-- The finisher (issue #167): a special move that ends a fight. Distances in studs, angles in degrees, times in seconds
-- from its start. See docs/systems/finisher.md.

return {
	remotes = { folder = "FinisherRemotes", finisher = "Finisher" }, -- in ReplicatedStorage, created by the server
	key = "G", -- an Enum.KeyCode name

	-- An enemy may be finished while its full stagger meter (or broken guard) holds it helpless, and also while its
	-- health is at most this share of its maximum; 0 leaves only the first
	lowHealthShare = 0.25,

	range = 8, -- between root parts, to start one
	rangeSlack = 2, -- the server allows this much more, because positions arrive late
	maxHeight = 4,

	distance = 4.8, -- the attacker stabs from this far in front of the enemy; the clips are made for it
	-- The attacker starts this much farther back and walks in; the player's clip steps in place for that long
	aside = 1, -- and this far to their own left, so that the blade, in the right hand, meets the middle of the chest
	walk = { distance = 3, time = 28 / 30, settle = 0.15 }, -- settle: how long it takes to get onto that line
	duration = 116 / 30, -- the attacker is locked, and safe from enemies, this long
	hitTime = 49 / 30, -- the blade arrives: impact frames, effects
	pullTime = 68 / 30, -- it comes out
	defeatTime = 96 / 30, -- the enemy falls apart

	-- The draft clips are not approved or published yet (assets/animation/drafts/make_finisher_v2.py). "" plays a
	-- placeholder: the combo's thrust for the player (with no walking legs), the enemy's stagger for the enemy.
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
		-- After the pull it swings forward, so that the wipe is seen: back eases to wipeBack
		wipeBack = -4,
		swingAt = 72 / 30,
		swingTime = 18 / 30,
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
